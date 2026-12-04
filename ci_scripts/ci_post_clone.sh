#!/bin/sh
set -eu

# Allow package build plugins to run without an interactive approval in Xcode Cloud.
# The spelling of Validatation is intentional: this is Xcode's preference key.
defaults write com.apple.dt.Xcode IDESkipPackagePluginFingerprintValidatation -bool YES
