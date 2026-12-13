use strict;
use warnings;
use utf8;
use FindBin;
use lib "$FindBin::Bin/lib";
use Test::More;
use Wire;

Wire::run_module('encoding', 18, 100);
done_testing;
