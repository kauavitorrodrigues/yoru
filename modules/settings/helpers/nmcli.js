.pragma library

// Splits one `-t -e yes` line on unescaped ':' and unescapes "\:" and "\\".
function splitTerse(line) {
    const out = [];
    let cur = "";
    for (let i = 0; i < line.length; i++) {
        const c = line[i];
        if (c === "\\" && i + 1 < line.length) {
            cur += line[i + 1];
            i++;
        } else if (c === ":") {
            out.push(cur);
            cur = "";
        } else {
            cur += c;
        }
    }
    out.push(cur);
    return out;
}

// Non-empty lines of a command's output.
function lines(text) {
    return text.split("\n").filter(l => l.length > 0);
}
