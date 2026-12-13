#!/usr/bin/env bash

dir="$HOME/.config/rofi/launchers/"
theme='style-1'

## Run
rofi \
    -show drun \
    -theme ${dir}/${theme}.rasi \
    --sorting-method  normal \
    -matching prefix
