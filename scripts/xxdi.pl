#!/usr/bin/env perl
#
# xxdi.pl - perl implementation of 'xxd -i' mode
#
# Copyright 2013 Greg Kroah-Hartman <gregkh@linuxfoundation.org>
# Copyright 2013 Linux Foundation
#
# Released under the GPLv2.
#
# Implements the "basic" functionality of 'xxd -i' in perl to keep build
# systems from having to build/install/rely on vim-core, which not all
# distros want to do.  But everyone has perl, so use it instead.
#

use strict;
use warnings;

my $indata;
my $var_name = "stdin";
my $full_output = (@ARGV > 0 && $ARGV[0] eq '-i') ? shift @ARGV : undef;

{
	local $/;
	my $fh;

	if (@ARGV) {
		$var_name = $ARGV[0];
		open($fh, '<:raw', $var_name) || die("xxdi.pl: Unable to open $var_name: $!\n");
	} elsif (! -t STDIN) {
		$fh = \*STDIN;
		undef $full_output;
	} else {
		die "usage: xxdi.pl [-i] [infile]\n";
	}

	$indata = readline $fh;

	close $fh;
}

my $len_data = length($indata);
my $num_digits_per_line = 12;

# Use the variable name of the file we read from, converting '/' and '.'
# to '_', or, if this is stdin, just use "stdin" as the name.
$var_name =~ s/\//_/g;
$var_name =~ s/\./_/g;
$var_name = "__$var_name" if $var_name =~ /^\d/;

binmode STDOUT;
print "unsigned char $var_name\[] = {" if $full_output;

my @lines;
for (my $off = 0; $off < $len_data; $off += $num_digits_per_line) {
	my $chunk = substr($indata, $off, $num_digits_per_line);
	my @bytes = unpack('C*', $chunk);
	push @lines, "\n  " . join(', ', map { sprintf('0x%.2x', $_) } @bytes);
}

print join(',', @lines) . "\n";
print "};\nunsigned int $var_name\_len = $len_data;\n" if $full_output;
