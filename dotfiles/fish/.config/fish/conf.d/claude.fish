# Claude Code with separate accounts, named in ./setup.sh accounts. The -yolo ones skip permission prompts.
for account in (cat ~/.config/quietkeys/claude-accounts 2>/dev/null)
    function claude-$account --wraps claude --inherit-variable account
        CLAUDE_CONFIG_DIR=$HOME/.claude-$account command claude $argv
    end
    function claude-$account-yolo --wraps claude --inherit-variable account
        claude-$account --dangerously-skip-permissions $argv
    end
end
set -e account
