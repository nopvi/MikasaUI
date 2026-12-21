function fish_greeting
    echo -ne '\x1b[38;5;16m'  # Set colour to primary
    echo '      __  __ _ _                   _   _ ___ '
    echo '     |  \/  (_) | ____ _ ___  __ _| | | |_ _|'
    echo '     | |\/| | | |/ / _` / __|/ _` | | | || | '
    echo '     | |  | | |   < (_| \__ \ (_| | |_| || | '
    echo '     |_|  |_|_|_|\_\__,_|___/\__,_|\___/|___|'
    set_color normal
    command -v fastfetch &> /dev/null && fastfetch --key-padding-left 5
end
