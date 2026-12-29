#----------------------------------------------------------
# Linux-specific Aliases
#----------------------------------------------------------

# Use ssh-ident
Function ssh { & "$HOME/.local/bin/ssh-ident" @args }

# Colorize ls output
# Note: needs to be 'Private:' so that 'ls' inside function bodies (this one and the ones below)
# refers to the actual command. Otherwise the function calls itself infinitely.
Function Private:ls { ls --color=tty @args }
# List almost all (A) files and directories, in human-readable (h) format, with indicator suffix (F).
# Also recursive (R) version.
Function la { ls --color=tty -lAFh @args }
Function lar { ls --color=tty -lARFh @args }

# Show open port information.
Function ports { ss --tcp --udp --all --processes }

# Display the size of each file/folder at depth 1 in current location in human-readable form.
Function dud { du -d 1 -h $args }
# Display the total size of all files/folders in current location in human-readable form.
Function dus { du -sh $args }

# Print PATH entries, one per line
Function path { $env:PATH.Split(":") }

# Date/time shortcuts
Function nowtime { date +"%T" }
Function nowdate { date +"%Y-%m-%d" }

# System management
Function sau { sudo apt update }
Function sauu { sudo apt upgrade }
Function sausau { sudo apt update; sudo apt upgrade }

# Process management
Function psd { ps -ww -fjp }
Function psall { ps -ww -efjH }
