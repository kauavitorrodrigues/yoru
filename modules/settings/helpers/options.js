.pragma library

// Option lists are [{ value, label }] (selects, segmented controls, menus, pickers).

// Index of the option whose value is `value`, or -1.
function indexOfValue(options, value) {
    for (let i = 0; i < options.length; i++) {
        if (options[i].value === value)
            return i;
    }
    return -1;
}

// Label of the option whose value is `value`, or "".
function labelOf(options, value) {
    const i = indexOfValue(options, value);
    return i >= 0 ? options[i].label : "";
}
