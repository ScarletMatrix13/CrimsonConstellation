#!/bin/bash

mkdir -p \
    $1/icons \
    $1/tgui/public \

cp tgstation.dmb tgstation.rsc $1/
cp -r icons/* $1/icons/
cp -r tgui/public/* $1/tgui/public/
# CORVAX EDIT ADD - ru_names.toml is built with the dmb and is not in the checkout the tests run from
mkdir -p $1/modular_corvax/modules/translations/public
cp modular_corvax/modules/translations/public/ru_names.toml $1/modular_corvax/modules/translations/public/
