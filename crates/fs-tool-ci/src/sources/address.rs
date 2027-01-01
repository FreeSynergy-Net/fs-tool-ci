//! Pattern: Specification (the addresses of our crate index are a closed set of exactly two strings, read from the one data file; nothing else is "our registry").

use toml::Value;

/// The one data file of the addresses of our crate indexes (`[[registry]]` = the new index, `[[old-registry]]` = the old git index until R6 deletes it).
const ADDRESSES: &str = include_str!("../../../../data/registry-address.toml");

/// The `url` of the first table of `key` in the data file, lower case, without a closing slash.
fn address_of(key: &str) -> Option<String> {
    let doc: Value = toml::from_str(ADDRESSES).ok()?;
    let url = doc.get(key)?.as_array()?.first()?.get("url")?.as_str()?;
    Some(url.trim_end_matches('/').to_ascii_lowercase())
}

/// Whether `url` (the part of a lock source after `registry+` or `sparse+`) is the new or the old index of the registry `freesynergy`.
/// The new index is compared exactly (lower case, one closing slash cut, nothing else: no `.git`, no other folder); the old one keeps its normal form (`.git` and slashes cut).
pub(crate) fn is_our_registry(url: &str) -> bool {
    let lower = url.to_ascii_lowercase();
    let exact = lower.strip_suffix('/').unwrap_or(&lower);
    if address_of("registry").is_some_and(|new| new == exact) {
        return true;
    }
    address_of("old-registry").is_some_and(|old| old == super::model::norm_registry(url))
}
