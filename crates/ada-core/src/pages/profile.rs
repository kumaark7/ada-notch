// Modified for FalseLight. See NOTICE for upstream attribution.
use std::collections::BTreeMap;
use std::sync::atomic::{AtomicU8, Ordering};

pub const PROFILE_KEY: &str = "performance_profile";
pub const PROFILE_OPTIONS: &[(&str, &str)] =
    &[("eco", "Eco"), ("balanced", "Balanced"), ("full", "Full")];

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
#[repr(u8)]
pub enum Profile {
    Eco,
    Balanced,
    Full,
}

static ACTIVE: AtomicU8 = AtomicU8::new(Profile::Balanced as u8);

impl Profile {
    pub fn from_settings(settings: &BTreeMap<String, String>) -> Self {
        match settings.get(PROFILE_KEY).map(String::as_str) {
            Some("eco") => Self::Eco,
            Some("full") => Self::Full,
            _ => Self::Balanced,
        }
    }

    pub fn apply(self) {
        ACTIVE.store(self as u8, Ordering::Relaxed);
    }

    pub fn active() -> Self {
        match ACTIVE.load(Ordering::Relaxed) {
            0 => Self::Eco,
            2 => Self::Full,
            _ => Self::Balanced,
        }
    }

    pub fn feature_default(self, id: &str) -> bool {
        if id == "clipboard" {
            return false;
        }
        match self {
            Self::Eco => matches!(
                id,
                "media" | "notifications" | "todo" | "calendar" | "focus" | "reminders"
            ),
            Self::Balanced => !matches!(id, "football" | "games"),
            Self::Full => true,
        }
    }
}

pub fn feature_enabled(settings: &BTreeMap<String, String>, id: &str) -> bool {
    if let Some(value) = settings.get(&format!("feature.{id}")) {
        return value == "1";
    }
    // Old explicit lists express the complete feature selection. Preserve it
    // until the user selects a preset, then retain deviations from old defaults.
    if let Some(disabled) = settings.get("disabled") {
        return !disabled.split(',').any(|item| item.trim() == id);
    }
    Profile::from_settings(settings).feature_default(id)
}

pub fn select_profile(settings: &mut BTreeMap<String, String>, profile: &str) {
    if let Some(disabled) = settings.remove("disabled") {
        for feature in super::ALL_FEATURES {
            let enabled = !disabled.split(',').any(|item| item.trim() == feature.id);
            if enabled != (feature.id != "clipboard") {
                settings
                    .entry(format!("feature.{}", feature.id))
                    .or_insert_with(|| if enabled { "1" } else { "0" }.into());
            }
        }
    }
    settings.insert(PROFILE_KEY.into(), profile.into());
}

pub fn flag_enabled(settings: &BTreeMap<String, String>, key: &str, default_on: bool) -> bool {
    if key == "mascot" && Profile::from_settings(settings) == Profile::Eco {
        return settings.get(key).is_some_and(|value| value == "1");
    }
    settings.get(key).map_or(default_on, |value| value == "1")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn eco_retains_live_essentials_and_overrides_survive_profile_changes() {
        let mut config = BTreeMap::new();
        select_profile(&mut config, "eco");
        assert!(feature_enabled(&config, "media"));
        assert!(feature_enabled(&config, "notifications"));
        assert!(!feature_enabled(&config, "weather"));
        assert!(!flag_enabled(&config, "mascot", true));
        config.insert("feature.weather".into(), "1".into());
        config.insert("feature.media".into(), "0".into());
        assert!(feature_enabled(&config, "weather"));
        select_profile(&mut config, "full");
        assert!(!feature_enabled(&config, "media"));
        assert!(feature_enabled(&config, "football"));
        assert!(!feature_enabled(&config, "clipboard"));
    }

    #[test]
    fn choosing_a_preset_retains_explicit_legacy_choices() {
        let mut config = BTreeMap::from([("disabled".into(), "media".into())]);
        assert!(feature_enabled(&config, "clipboard"));
        select_profile(&mut config, "eco");
        assert!(feature_enabled(&config, "clipboard"));
        assert!(!feature_enabled(&config, "media"));
        assert!(!feature_enabled(&config, "football"));
    }
}
