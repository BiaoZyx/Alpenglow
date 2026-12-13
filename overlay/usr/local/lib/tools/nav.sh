#!/bin/sh
# @file    nav.sh
# @author  BiaoZyx
# @email   zivon_xue@disroot.org
# @date    2026-12-13
# @brief   nav - navigation helpers (source this file)

mkcd() {
	[ $# -eq 1 ] || {
		printf 'Usage: mkcd <dir>\n' >&2
		return 1
	}
	_nav_dir=$1
	mkdir -p "$_nav_dir" && cd "$_nav_dir"
}

up() {
	_nav_n=${1:-1}
	case "$_nav_n" in
	'' | *[!0-9]*)
		printf 'up: not a number: %s\n' "$_nav_n" >&2
		return 1
		;;
	esac
	_nav_p=
	_nav_i=0
	while [ "$_nav_i" -lt "$_nav_n" ]; do
		_nav_p="$_nav_p../"
		_nav_i=$((_nav_i + 1))
	done
	cd "$_nav_p"
}

ff() {
	[ $# -ge 1 ] || {
		printf 'Usage: ff <name-pattern>\n' >&2
		return 1
	}
	_nav_pat=$1
	find . -name "*$_nav_pat*" 2>/dev/null
}

fgr() {
	[ $# -ge 2 ] || {
		printf 'Usage: fgr <pattern> <dir>\n' >&2
		return 1
	}
	_nav_pat=$1
	_nav_dir=$2
	grep -rn -- "$_nav_pat" "$_nav_dir" 2>/dev/null
}
