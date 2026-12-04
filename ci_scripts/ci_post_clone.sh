#!/bin/sh
set -eu

# Allow package build plugins to run without an interactive approval in Xcode Cloud.
# The spelling of Validatation is intentional: this is Xcode's preference key.
defaults write com.apple.dt.Xcode IDESkipPackagePluginFingerprintValidatation -bool YES

# Xcode Cloud owns the build number it uploads to TestFlight. Before the first
# Cloud build for an existing app, set Next Build Number above the highest
# TestFlight build in App Store Connect > Xcode Cloud > Settings > Build Number.
