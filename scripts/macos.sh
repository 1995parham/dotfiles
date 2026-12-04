#!/usr/bin/env bash

usage() {
    echo "setup macos and aqua"

    # shellcheck disable=1004,2016
    echo '

 _ __ ___   __ _  ___ ___  ___
| |_ ` _ \ / _` |/ __/ _ \/ __|
| | | | | | (_| | (_| (_) \__ \
|_| |_| |_|\__,_|\___\___/|___/
  '
}

root=${root:?"root must be set"}

app_exists() {
    local app_path="$1"
    if [ -d "$app_path" ]; then
        return 0
    else
        return 1
    fi
}

add_to_dock_if_exists() {
    local app_path="$1"
    local app_name
    app_name=$(basename "$app_path")

    if app_exists "$app_path"; then
        defaults write com.apple.dock persistent-apps -array-add "<dict><key>tile-data</key><dict><key>file-data</key><dict><key>_CFURLString</key><string>file://$app_path</string><key>_CFURLStringType</key><integer>15</integer></dict></dict></dict>"
        list_item "$app_name" "success" 1
    else
        list_item "$app_name (not found)" "warning" 1
    fi
}

main_brew() {
    section_header "System Configuration" 60 "="

    msg 'Lock screen'

    if [[ "$USER" =~ .*parham.* ]]; then
        sudo defaults write /Library/Preferences/com.apple.loginwindow LoginwindowText "Welcome to Parham and Elaheh's Mac. Please treat our digital space with the same respect you'd show our home. For access, kindly text or call us."
    fi

    msg 'Disable Siri'
    defaults write com.apple.assistant.support 'Assistant Enabled' -bool false
    defaults write com.apple.assistant.backedup 'Use device speaker for TTS' -int 3
    launchctl disable "user/$UID/com.apple.assistantd"
    launchctl disable "gui/$UID/com.apple.assistantd"
    sudo launchctl disable 'system/com.apple.assistantd'
    launchctl disable "user/$UID/com.apple.Siri.agent"
    launchctl disable "gui/$UID/com.apple.Siri.agent"
    sudo launchctl disable 'system/com.apple.Siri.agent'
    defaults write com.apple.SetupAssistant 'DidSeeSiriSetup' -bool True
    defaults write com.apple.systemuiserver 'NSStatusItem Visible Siri' 0
    defaults write com.apple.Siri 'StatusMenuVisible' -bool false
    defaults write com.apple.Siri 'UserHasDeclinedEnable' -bool true
    defaults write com.apple.assistant.support 'Siri Data Sharing Opt-In Status' -int 2

    section_header "General UI/UX" 60 "="

    # Close any open System Preferences panes, to prevent them from overriding
    # settings we're about to change
    osascript -e 'tell application "System Preferences" to quit'

    # Disable the “Are you sure you want to open this application?” dialog
    defaults write com.apple.LaunchServices LSQuarantine -bool false

    # Set highlight color to orange
    defaults write NSGlobalDomain AppleAccentColor -int 1
    defaults write NSGlobalDomain AppleAquaColorVariant -int 1
    defaults write NSGlobalDomain AppleHighlightColor -string "1.000000 0.874510 0.701961 Orange"
    defaults write NSGlobalDomain AppleInterfaceStyle -string "Dark"

    section_header "Keyboard & Shortcuts" 60 "="

    running 'Configuring keyboard shortcuts'

    # Use command + H/L to move between spaces
    # Modifier value: Command = 1048576
    # Key code: H = 4, L = 37
    # ASCII: 104 (h), 108 (l)
    defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 79 "<dict><key>enabled</key><true/><key>value</key><dict><key>type</key><string>standard</string><key>parameters</key><array><integer>104</integer><integer>4</integer><integer>1048576</integer></array></dict></dict>"
    defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 81 "<dict><key>enabled</key><true/><key>value</key><dict><key>type</key><string>standard</string><key>parameters</key><array><integer>108</integer><integer>37</integer><integer>1048576</integer></array></dict></dict>"

    # Disable Ctrl+Space (Input Source switching) to avoid conflicts with tmux
    # Key 60 = "Select the previous input source" (Ctrl+Space)
    # Key 61 = "Select next source in Input menu" (Ctrl+Option+Space)
    #
    # These must go through `defaults` like every other hotkey above. Editing
    # the plist with PlistBuddy writes the file behind cfprefsd's back, which
    # caches the domain in memory: the edit can be silently discarded when
    # cfprefsd next flushes, and it never reaches the live hotkey registration.
    # Only relevant with 2+ input sources installed -- with a single layout
    # macOS never grabs Ctrl+Space at all.
    #
    # A live grab here is easy to identify: pressing Ctrl+Space visibly switches
    # the keyboard layout. If the key vanishes with no layout change, something
    # else is eating it -- see the Maccy block below.
    defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 60 "<dict><key>enabled</key><false/><key>value</key><dict><key>type</key><string>standard</string><key>parameters</key><array><integer>32</integer><integer>49</integer><integer>262144</integer></array></dict></dict>"
    defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 61 "<dict><key>enabled</key><false/><key>value</key><dict><key>type</key><string>standard</string><key>parameters</key><array><integer>32</integer><integer>49</integer><integer>786432</integer></array></dict></dict>"

    # Apply keyboard shortcut changes immediately
    /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u

    ok 'Keyboard shortcuts configured and activated'
    msg 'Input-source shortcuts need a logout to fully release Ctrl+Space' 'notice'

    # Maccy binds a global hotkey to "toggle preview", and as of 2.7.0 it is
    # Ctrl+Space -- which swallows the tmux prefix system wide. Toggling the
    # preview does nothing unless Maccy's popup is already open, so the key just
    # disappears with no visible effect in any application. Move it to
    # Option+Space, matching Maccy's other Option bindings (Option+P pin,
    # Option+Delete delete).
    #
    # Carbon encoding: keyCode 49 = Space; modifiers Cmd=256, Shift=512,
    # Option=2048, Control=4096, summed. Cross-check any decode against
    # KeyboardShortcuts_popup, which should read Cmd+Shift+C (Maccy's default).
    #
    # Maccy is sandboxed, so its prefs live in the container rather than
    # ~/Library/Preferences. A plain `defaults write org.p0deje.Maccy` targets a
    # domain the app never reads and silently does nothing. Maccy also rewrites
    # the file from memory on exit, so it has to be quit before writing.
    maccy_prefs="$HOME/Library/Containers/org.p0deje.Maccy/Data/Library/Preferences/org.p0deje.Maccy"

    if [ -f "${maccy_prefs}.plist" ]; then
        maccy_was_running=false
        if pgrep -x Maccy >/dev/null; then
            maccy_was_running=true
            osascript -e 'quit app "Maccy"' >/dev/null 2>&1 || true
            sleep 1
        fi

        defaults write "$maccy_prefs" KeyboardShortcuts_togglePreview -string '{"carbonKeyCode":49,"carbonModifiers":2048}'

        if [ "$maccy_was_running" = true ]; then
            open -a Maccy >/dev/null 2>&1 || true
        fi

        ok 'Maccy toggle-preview moved off Ctrl+Space'
    else
        msg 'Maccy prefs not found; if Ctrl+Space dies, check its "Toggle preview" shortcut' 'notice'
    fi

    section_header "Spotlight Configuration" 60 "="

    running 'Configuring Spotlight to search only Applications'

    # Configure Spotlight to search only Applications
    # This disables all other search categories and privacy-invasive features
    defaults write com.apple.spotlight orderedItems -array \
        '{"enabled" = 1;"name" = "APPLICATIONS";}' \
        '{"enabled" = 0;"name" = "SYSTEM_PREFS";}' \
        '{"enabled" = 0;"name" = "DIRECTORIES";}' \
        '{"enabled" = 0;"name" = "PDF";}' \
        '{"enabled" = 0;"name" = "FONTS";}' \
        '{"enabled" = 0;"name" = "DOCUMENTS";}' \
        '{"enabled" = 0;"name" = "MESSAGES";}' \
        '{"enabled" = 0;"name" = "CONTACT";}' \
        '{"enabled" = 0;"name" = "EVENT_TODO";}' \
        '{"enabled" = 0;"name" = "IMAGES";}' \
        '{"enabled" = 0;"name" = "BOOKMARKS";}' \
        '{"enabled" = 0;"name" = "MUSIC";}' \
        '{"enabled" = 0;"name" = "MOVIES";}' \
        '{"enabled" = 0;"name" = "PRESENTATIONS";}' \
        '{"enabled" = 0;"name" = "SPREADSHEETS";}' \
        '{"enabled" = 0;"name" = "SOURCE";}' \
        '{"enabled" = 0;"name" = "MENU_DEFINITION";}' \
        '{"enabled" = 0;"name" = "MENU_OTHER";}' \
        '{"enabled" = 0;"name" = "MENU_CONVERSION";}' \
        '{"enabled" = 0;"name" = "MENU_EXPRESSION";}' \
        '{"enabled" = 0;"name" = "MENU_WEBSEARCH";}' \
        '{"enabled" = 0;"name" = "MENU_SPOTLIGHT_SUGGESTIONS";}'

    # Apply changes immediately by restarting the preferences daemon
    killall cfprefsd

    ok 'Spotlight configured to search only Applications'

    section_header "Trackpad" 60 "="

    # Use tap instead of click. Secondary click with two finger tap.
    defaults write com.apple.driver.AppleMultitouch Clicking -int 1
    defaults write com.apple.driver.AppleMultitouch TrackpadRightClick -bool true
    defaults -currentHost write NSGlobalDomain com.apple.trackpad.enableSecondaryClick -bool true
    defaults -currentHost write NSGlobalDomain com.apple.mouse.tapBehavior -int 0

    section_header "Dock & Applications" 60 "="

    running 'Configuring dock applications'

    # the host's own list replaces the default one
    local dock_list
    dock_list="$root/hosts/$(_host_short)/macos/dock"
    if [ ! -f "$dock_list" ]; then
        dock_list="$root/macos/dock"
    fi
    msg "dock applications from ${dock_list#"$root/"}"

    defaults write com.apple.dock persistent-apps -array
    local app
    while IFS= read -r app || [ -n "$app" ]; do
        [[ -z "$app" || "$app" == \#* ]] && continue
        add_to_dock_if_exists "/Applications/$app.app"
    done <"$dock_list"

    # Dock position on screen
    # options: left, bottom, right
    if [[ "$USER" == "parham" ]]; then
        defaults write com.apple.dock orientation -string "left"
    else
        defaults write com.apple.dock orientation -string "bottom"
    fi

    # Enable file vault
    fdesetup status
    if fdesetup status | grep "Off"; then
        if yes_or_no 'Do you want to enable file vault?'; then
            sudo fdesetup enable
        fi
    fi

    section_header "Menu Bar & Control Center" 60 "="

    running 'Configuring menu bar and control center items'

    # Show date
    # when space allows = 0
    # always = 1
    # never = 2
    defaults write com.apple.menuextra.clock ShowDate -int 1

    # Show the day of the week
    defaults write com.apple.menuextra.clock ShowDayOfWeek -bool true

    # Style (not analog)
    defaults write com.apple.menuextra.clock IsAnalog -bool false

    # Use a 24-hour clock
    defaults write com.apple.menuextra.clock Show24Hour -bool false

    # Show AM/PM
    defaults write com.apple.menuextra.clock ShowAMPM -bool true

    # Flash the time separators
    defaults write com.apple.menuextra.clock FlashDateSeparators -bool false

    # Display the time with seconds
    defaults write com.apple.menuextra.clock ShowSeconds -bool false

    # Set timeserver and system timezone
    sudo systemsetup -settimezone Europe/Madrid
    sudo systemsetup -setusingnetworktime on
    sudo systemsetup -setnetworktimeserver pool.ntp.org

    # Disable gatekeeper
    msg 'Globally disabling the assessment system needs to be confirmed in System Settings means you need set application source from anywhere in the system settings' 'error'
    sudo spctl --master-disable || true

    ok 'Menu bar and control center configured'

    section_header "Security & Privacy" 60 "="

    # Bluetooth
    # show in menu bar = 18, true
    # don't show in menu bar = 24, false
    defaults -currentHost write com.apple.controlcenter Bluetooth -int 18
    defaults write com.apple.controlcenter "NSStatusItem Visible Bluetooth" -bool true

    # Sound
    # always show in menu bar = 18, true
    # show when active = 2
    # don't show in menu bar = 8, false
    defaults -currentHost write com.apple.controlcenter Sound -int 18
    defaults write com.apple.controlcenter "NSStatusItem Visible Sound" -bool true

    # Group windows by application
    defaults write com.apple.dock expose-group-apps -bool true

    # Keep Spaces in a fixed order.
    #
    # The default is to rearrange them by most-recent use, which makes the
    # Cmd+H/Cmd+L bindings above ("move left/right a space") non-deterministic:
    # the same keystroke lands somewhere different depending on what was
    # focused last.
    #
    # Worth knowing even with this set: macOS promotes every tiled-window group
    # into its own space alongside the real desktops, and those groups are
    # created and destroyed as windows get tiled. Cmd+H/Cmd+L walk through them
    # too, so a machine with one desktop and several tile groups still feels
    # like the shortcuts are misbehaving. Check `defaults read com.apple.spaces`
    # and look for entries with `type = 4` / a TileLayoutManager; un-tile them
    # from Mission Control, or turn off the tiling gestures with
    # `defaults write com.apple.WindowManager EnableTilingByEdgeDrag -bool false`
    # (plus EnableTopTilingByEdgeDrag and EnableTilingOptionAccelerator).
    defaults write com.apple.dock mru-spaces -bool false

    # Battery
    # show in menu bar & show in control center = 3, true
    # show in menu bar & don't show in control center = 6, true
    # don't show in menu bar & show in control center = 9, false
    # don't show in menu bar & don't show in control center = 12, false
    defaults -currentHost write com.apple.controlcenter Battery -int 3
    defaults write com.apple.controlcenter "NSStatusItem Visible Battery" -bool true
    # Show percentage
    defaults -currentHost write com.apple.controlcenter BatteryShowPercentage -bool true

    # Don’t show recent applications in Dock
    defaults write com.apple.dock show-recents -bool false

    # Set the icon size of Dock items to 36 pixels
    if [[ "$USER" == "parham" ]]; then
        defaults write com.apple.dock tilesize -int 36
    else
        defaults write com.apple.dock tilesize -int 48
    fi

    # Show indicator lights for open applications in the Dock
    defaults write com.apple.dock show-process-indicators -bool true

    # Automatically hide and show the Dock
    defaults write com.apple.dock autohide -bool false

    killall Dock
    ok 'Dock configured and restarted'

    section_header "Locale & Finder" 60 "="

    # wake the machine when the laptop lid (or clamshell) is opened
    sudo pmset -a lidwake 0

    # change system languages and locale (please logout/login to work)
    defaults write NSGlobalDomain AppleLocale -string en_US
    defaults write NSGlobalDomain AppleLanguages -array "en-US" "fa-IR"

    # change new finder window dafault path
    defaults write com.apple.finder NewWindowTarget -string "PfLo"
    defaults write com.apple.finder NewWindowTargetPath -string "file:///$HOME/Downloads"

    killall Finder

    touch ~/.hushlogin

    section_header "Manual Setup Required" 60 "="

    # Architecture for "Did you do it?" interactive prompts:
    # Each manual configuration step follows this pattern:
    # 1. Empty msg line for spacing
    # 2. Main prompt with 'notice' type describing what needs to be done
    # 3. Detailed step-by-step instructions using msg with 'info' type:
    #    - Start each step with numbered list (1., 2., 3., etc.)
    #    - Include exact paths to System Settings or app locations
    #    - Provide specific UI elements to click/check/uncheck
    #    - Add context about what each step accomplishes
    #    - Include a "Quick command" line with an 'open' command to launch settings directly
    # 4. yes_or_no call with "macos" context and 'Did you do it?' question
    #
    # This format ensures users have complete information to perform manual tasks
    # without needing to search for settings or guess at paths.

    msg
    msg 'Setup an internet account for xandikos for Calendar and Contacts' 'notice'
    msg '  1. Open System Settings > Internet Accounts' 'info'
    msg '  2. Click "Add Account..." button' 'info'
    msg '  3. Select "Add Other Account..." at the bottom' 'info'
    msg '  4. Choose "CalDAV account" for Calendar or "CardDAV account" for Contacts' 'info'
    msg '  5. Enter your xandikos server details (server address, username, password)' 'info'
    msg '  6. Repeat steps 3-5 for the other service if needed' 'info'
    msg '  Quick command to open settings: open "x-apple.systempreferences:com.apple.Internet-Accounts"' 'info'
    yes_or_no "macos" 'Did you do it?'

    msg
    msg 'Register Right Index Finger for fingerprint sensor' 'notice'
    msg '  1. Open System Settings > Touch ID & Password' 'info'
    msg '  2. Click the lock icon to authenticate' 'info'
    msg '  3. Click "Add Fingerprint..." button' 'info'
    msg '  4. Follow the on-screen instructions to scan your right index finger' 'info'
    msg '  5. Lift and rest your finger repeatedly until the fingerprint is fully registered' 'info'
    msg '  Quick command to open settings: open "x-apple.systempreferences:com.apple.preferences.password"' 'info'
    yes_or_no "macos" 'Did you do it?'

    msg
    msg 'Run "Maccy" and configure it - Launch at login, Check for updates automatically' 'notice'
    msg '  1. Launch Maccy from Applications folder or Spotlight' 'info'
    msg '  2. Click the Maccy icon in the menu bar' 'info'
    msg '  3. Select "Preferences..." from the dropdown menu' 'info'
    msg '  4. In the "General" tab, check "Launch at login"' 'info'
    msg '  5. In the "General" tab, check "Check for updates automatically"' 'info'
    msg '  6. Adjust other settings as needed (e.g., paste automatically, sound effects)' 'info'
    yes_or_no "macos" 'Did you do it?'

    msg
    msg 'Run "KeepingYouAwake" and configure it - Start at login, Activate on Launch, Allow the display to sleep' 'notice'
    msg '  1. Launch KeepingYouAwake from Applications folder or Spotlight' 'info'
    msg '  2. Click the KeepingYouAwake icon in the menu bar (coffee cup icon)' 'info'
    msg '  3. Select "Preferences..." from the dropdown menu' 'info'
    msg '  4. In the "General" tab, check "Start at login"' 'info'
    msg '  5. Check "Activate on Launch" to automatically prevent sleep when app starts' 'info'
    msg '  6. Check "Allow the display to sleep" to only prevent system sleep, not screen sleep' 'info'
    yes_or_no "macos" 'Did you do it?'

    msg
    msg 'Grant Full Disk Access to Terminal for unrestricted file access' 'notice'
    msg '  1. Open System Settings > Privacy & Security > Full Disk Access' 'info'
    msg '  2. Click the lock icon to authenticate' 'info'
    msg '  3. Click the + button and add your terminal app:' 'info'
    msg '     - Terminal.app: /Applications/Utilities/Terminal.app' 'info'
    msg '     - iTerm2: /Applications/iTerm.app' 'info'
    msg '     - Elabrava: /Applications/Elabrava.app' 'info'
    msg '     - Ghostty: /Applications/Ghostty.app' 'info'
    msg '  4. Restart your terminal after granting access' 'info'
    msg '  Quick command to open settings: open "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"' 'info'
    yes_or_no "macos" 'Did you do it?'
}

main() {
    return 0
}

main_parham() {
    msg 'setting profile picture'
    if [ ! -f 1995parham.png ]; then
        wget https://github.com/1995parham.png
    fi
    if [ ! -f 1995parham.jpg ]; then
        sips -s format jpeg 1995parham.png --out 1995parham.jpg
    fi
    import_profile_pic parham 1995parham.jpg
    rm 1995parham.png
    rm 1995parham.jpg
}

import_profile_pic() {
    user="$1"
    image="$2"
    sudo dscl . delete "/Users/$user" JPEGPhoto
    sudo dscl . delete "/Users/$user" Picture
    tmp="$(mktemp)"
    printf "0x0A 0x5C 0x3A 0x2C dsRecTypeStandard:Users 2 dsAttrTypeStandard:RecordName externalbinary:dsAttrTypeStandard:JPEGPhoto\n%s:%s" "$user" "$image" >"$tmp"
    dsimport "$tmp" /Local/Default M
    rm "$tmp"
}
