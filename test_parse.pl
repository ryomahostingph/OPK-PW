use strict;
use warnings;
use feature 'say';

sub parse_portal_conversation_args {
    my ($text) = @_;
    my @args;

    pos($text) = 0;
    my $len = length($text);

    while ((pos($text) // 0) < $len) {
        # Skip whitespace
        $text =~ /\G\s+/gc;
        last if !defined pos($text) || pos($text) >= $len;

        # 1) key="quoted value" or key=unquoted
        if ($text =~ /\G([A-Za-z]+)=(?:"((?:\\.|[^"])*)"|([^\s"]+))/gc) {
            my ($key, $q, $u) = ($1, $2, $3);
            push @args, defined $q ? qq{$key="$q"} : "$key=$u";
            $text =~ /\G\s*/gc;
            next;
        }

        # 2) r~/.../flags (regex token)
        if ($text =~ /\Gr~\/((?:\\.|[^\/])+)\/([a-z]*)/gc) {
            my ($regex, $flags) = ($1, $2 // '');
            push @args, "r~/$regex/$flags";
            $text =~ /\G\s*/gc;
            next;
        }

        # 3) Generic quoted string (keep quotes)
        if ($text =~ /\G("(?:(?:\\.|[^"])*)"|'(?:(?:\\.|[^'])*)')/gc) {
            push @args, $1;
            $text =~ /\G\s*/gc;
            next;
        }

        # 4) Bare token
        if ($text =~ /\G(\S+)/gc) {
            push @args, $1;
            $text =~ /\G\s*/gc;
            next;
        }

        # Safety
        pos($text) = (pos($text) // 0) + 1;
    }

    return @args;
}

# --- Test cases ---
for my $s (
    q|c t="Lord Knight Seyren" r="Yes please" r~/Knight\s+Seyren/i n|,
    q|t="He said \"Hi\" to me"|,
    q|t=SimpleWord|,
) {
    say "INPUT: $s";
    my @t = parse_portal_conversation_args($s);
    say "TOKENS:";
    say "  $_" for @t;
    say "-" x 30;
}
