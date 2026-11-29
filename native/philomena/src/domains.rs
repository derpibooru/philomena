use std::collections::BTreeSet;
use std::env;
use std::sync::LazyLock;

use url::{Position, Url};

pub type DomainSet = BTreeSet<String>;

static DOMAINS: LazyLock<Option<DomainSet>> = LazyLock::new(|| {
    if let Ok(domains) = env::var("SITE_DOMAINS") {
        return Some(domains.split(',').map(|s| s.to_string()).collect());
    }

    None
});

pub fn get() -> &'static Option<DomainSet> {
    &DOMAINS
}

fn try_relativize(domains: &DomainSet, url: &str) -> Option<String> {
    let parsed = Url::parse(url).ok()?;

    if matches!(parsed.scheme(), "http" | "https")
        && parsed.host_str().is_some_and(|host| domains.contains(host))
    {
        return match &parsed[Position::BeforePath..] {
            relative if relative.starts_with("//") => None,
            "" => Some("/".into()),
            relative => Some(relative.into()),
        };
    }

    None
}

pub fn relativize(domains: &DomainSet, url: &str) -> String {
    try_relativize(domains, url).unwrap_or_else(|| url.into())
}
