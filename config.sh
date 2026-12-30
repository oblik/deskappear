# Everything that identifies a release. Raise BUILD for every upload, VERSION for every release.
NAME=Deskappear
BUNDLE_ID=com.deskappear.app   # can't change after the first public release
VERSION=1.0.0
BUILD=1
MIN_MACOS=14.0
COPYRIGHT="© 2026 Oblik"

# Where the app looks for new versions, and the key that proves they are ours. Installed copies
# keep using both forever, so never change them. The secret half stays in the release Mac's keychain.
UPDATE_ADDRESS=${UPDATE_ADDRESS:-https://github.com/oblik/deskappear/releases/latest/download/update.json}
UPDATE_KEY=${UPDATE_KEY:-d7thOVtXpRofW5oU4yU1HoTbLJarn7Pk88B6H01Iv9A=}
