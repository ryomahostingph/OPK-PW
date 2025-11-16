package pw_anti_captcha;

use strict;
use warnings;

use Plugins;
use Log qw(message warning);
use Commands;
use Time::HiRes qw(sleep);

Plugins::register('PoringWorld', 'Captcha', \&on_unload);
my $logHook = Log::addHook(\&console_hook, "console");

message "[captchaFetcher] Plugin loaded. Waiting for antibot URL...\n", "info";

my %SEEN_URL;
my $fail_count = 0;

sub console_hook {
    my ($type, $domain, $level, $verbosity, $msg) = @_;
    return unless defined $msg;

    while ($msg =~ m#(https?://antibot\.capcha\.online/antibot2\.php\?hash=[^\s<>"']+)#ig) {
        my $url = $1;
        next if $SEEN_URL{$url}++;

        message "[captchaFetcher] Detected Anti-Bot URL: $url\n", "success";
        solve_antibot($url);
    }
}

sub solve_antibot {
    my ($url) = @_;

    message "[captchaFetcher] Fetching Anti-Bot Captcha\n", "info";

    my $cmd = qq{
        curl -s -L
          -A "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/123.0.0.0 Safari/537.36"
          -e "https://google.com"
          -H "Accept: text/html"
          -H "Accept-Language: en-US,en;q=0.9"
          -c cookies.txt
          -b cookies.txt
          "$url"
    };

    my $html = `$cmd`;

    unless (defined $html && length $html) {
        warning "[captchaFetcher] curl returned no data.\n";
        return;
    }

    my $code;
    if ($html =~ /window\.verificationCode\s*=\s*["']?(\d+)["']?/i) {
        $code = $1;
    }

    unless ($code) {
        $fail_count++;
        warning "[captchaFetcher] Could not find window.verificationCode in HTML. Attempt $fail_count/5\n";

        if ($fail_count >= 5) {
            warning "[PoringWorld-Anti-Bot] Failed $fail_count times, disconnecting...\n";
            Commands::run("quit");
            $fail_count = 0;
        }

        return;
    }

    $fail_count = 0;
    message "[captchaFetcher] Solved Anti-Bot code: $code\n", "success";
    Commands::run("talk num $code");
}

sub on_unload {
    Log::delHook($logHook) if defined $logHook;
    message "[captchaFetcher] Plugin unloaded.\n", "info";
}

1;
