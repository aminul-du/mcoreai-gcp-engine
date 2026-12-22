# Startup for the interactive MCore development shell.
if [[ $- == *i* ]]; then
    printf '%s\n' 'MCore | ShorbornoAI' \
        'Engineering Intelligence for the World.' \
        'AIS signature label: MCORE-FDR-AIS-001'
    export PS1='[MCore \w]\$ '
fi
export HOME=/workspace
