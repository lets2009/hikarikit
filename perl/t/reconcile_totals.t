use strict;
use warnings;
use utf8;
use FindBin;
use lib "$FindBin::Bin/lib";
use Test::More;
use Wire;

Wire::run_module('reconcile_totals', 12, 100);
done_testing;
