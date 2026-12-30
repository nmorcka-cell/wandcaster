//! Turns an EasyList-style filter list into a WebKit content rule list.
//! Usage: make-rules <list.txt> <rules.json>

use adblock::content_blocking::{CbRule, CbType};
use adblock::lists::{FilterSet, ParseOptions};
use std::collections::{HashMap, HashSet};
use std::{env, fs, process};

/// WebKit refuses a rule list with more rules than this.
const RULE_LIMIT: usize = 150_000;
const HOST_PREFIX: &str = r"^[^:]+:(//)?([^/]+\.)?";

fn main() {
    let args: Vec<String> = env::args().collect();
    let [_, input, output] = args.as_slice() else {
        eprintln!("usage: make-rules <list.txt> <rules.json>");
        process::exit(2);
    };
    let list = fs::read_to_string(input).expect("cannot read the filter list");
    let rules = convert(&list);
    assert!(rules.len() > 1_000, "only {} rules: is {input} a filter list?", rules.len());
    assert!(rules.len() <= RULE_LIMIT, "{} rules is over WebKit's limit", rules.len());
    fs::write(output, serde_json::to_vec(&rules).unwrap()).expect("cannot write the rules");
    println!("{output}: {} rules", rules.len());
}

fn convert(list: &str) -> Vec<CbRule> {
    let mut set = FilterSet::new(true);
    set.add_filter_list(apply_hiding_exceptions(list), ParseOptions::default());
    let (mut rules, _) = set.into_content_blocking().expect("the set is in debug mode");

    // The converter drops the "^" that ends a host, so "||t.co^" would also block t.com.
    let whole_hosts: HashSet<String> = list
        .lines()
        .filter_map(|line| line.trim_start_matches("@@").strip_prefix("||"))
        .filter_map(|rest| rest.split_once('^'))
        .filter(|(host, rest)| !host.contains(['/', '*']) && (rest.is_empty() || rest.starts_with('$')))
        .map(|(host, _)| format!("{HOST_PREFIX}{}", host.replace('.', r"\.")))
        .collect();
    for rule in &mut rules {
        if whole_hosts.contains(&rule.trigger.url_filter) {
            rule.trigger.url_filter.push_str("[:/]");
        }
    }

    // WebKit rejects the whole list if one of these is present.
    rules.retain(|rule| {
        let trigger = &rule.trigger;
        !trigger.url_filter.is_empty()
            && ![&trigger.if_domain, &trigger.unless_domain]
                .into_iter()
                .flatten()
                .any(|domains| domains.is_empty() || domains.iter().any(|d| d.contains('/')))
            && (rule.action.typ != CbType::CssDisplayNone || rule.action.selector.is_some())
    });

    // The converter ends with "ignore previous rules" for every page, which would undo the hiding rules.
    rules.sort_by_key(|rule| rule.action.typ == CbType::CssDisplayNone);
    rules
}

/// WebKit has no "do not hide" rule, so "site#@#x" becomes "~site" on each rule that hides x.
/// Google's own rules use "www.google.*", which WebKit cannot express either.
fn apply_hiding_exceptions(list: &str) -> String {
    let mut exceptions: HashMap<&str, Vec<&str>> = HashMap::new();
    for line in list.lines() {
        if let Some((domains, selector)) = line.split_once("#@#") {
            exceptions.entry(selector).or_default().extend(domains.split(',').filter(|d| !d.is_empty()));
        }
    }

    let mut out = String::with_capacity(list.len());
    for line in list.lines().filter(|line| !line.contains("#@#")) {
        match line.split_once("##") {
            Some((domains, selector)) if !line.starts_with('!') => {
                let excepted = exceptions.get(selector).map(Vec::as_slice).unwrap_or_default();
                let mut kept: Vec<String> = domains
                    .split(',')
                    .filter(|d| !d.is_empty() && !excepted.contains(d))
                    .map(|d| d.replace("google.*", "google.com"))
                    .collect();
                if kept.is_empty() && !domains.is_empty() {
                    continue;
                }
                // A rule cannot both name sites and exclude sites, so exclude only on generic rules.
                if kept.iter().all(|d| d.starts_with('~')) {
                    kept.extend(excepted.iter().filter(|d| !d.ends_with(".*")).map(|d| format!("~{d}")));
                }
                out.push_str(&format!("{}##{selector}\n", kept.join(",")));
            }
            _ => {
                out.push_str(line);
                out.push('\n');
            }
        }
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    fn json(list: &str) -> String {
        serde_json::to_string(&convert(list)).unwrap()
    }

    #[test]
    fn host_rule_stops_at_the_end_of_the_host() {
        assert!(json("||t.co^$third-party").contains(r"t\\.co[:/]"));
        assert!(!json("||t.co/x^").contains("[:/]"));
    }

    #[test]
    fn hiding_exception_moves_onto_the_rule() {
        let out = json("##.ad\ngood.com#@#.ad");
        assert!(out.contains(r#""unless-domain":["*good.com"]"#), "{out}");
        assert!(!json("good.com##.ad\ngood.com#@#.ad").contains(".ad"));
    }

    #[test]
    fn hiding_rules_come_after_the_page_exception() {
        assert_eq!(convert("##.ad\n||ads.com^").last().unwrap().action.typ, CbType::CssDisplayNone);
    }

    #[test]
    fn google_search_ads_are_hidden() {
        let out = json("www.google.*###tads[aria-label]");
        assert!(out.contains("*www.google.com") && out.contains("#tads"), "{out}");
    }
}
