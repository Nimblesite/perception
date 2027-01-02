//! Read a formula file (`src/synth/src/*.lean`) the way the compiler does: as the Osprey it generates. So a proof about
//! a module that calls a generated formula is about the formula that ships, never about a copy kept here.

use crate::signatures::signatures;

/// The modules the compiler generates from formula files, for the formulas that production modules under proof call.
pub(super) const GENERATED: &[&str] = &[
    "AllpassStages",
    "DistortionMath",
    "GranularMath",
    "PhysicalExact",
    "SpectralExact",
];

fn uncommented(lean: &str) -> String {
    let mut pieces = lean.split("/-");
    let first = pieces.next().unwrap_or_default().to_string();
    pieces.fold(first, |kept, piece| {
        kept + piece.split_once("-/").map_or("", |(_, after)| after)
    })
}

/// Arithmetic on names and numbers reads the same in both languages, except that Osprey writes `2` as `2.0`.
fn arithmetic(body: &str) -> Result<String, String> {
    let mut words = Vec::new();
    for word in body.replace('(', " ( ").replace(')', " ) ").split_whitespace() {
        if word.bytes().all(|b| b.is_ascii_digit()) {
            words.push(format!("{word}.0"));
        } else if matches!(word, "+" | "-" | "*" | "/" | "(" | ")")
            || word.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'.')
                && !matches!(word, "let" | "if" | "then" | "else" | "min" | "max")
        {
            words.push(word.into());
        } else {
            return Err(format!("unsupported in a reflected formula: {word}"));
        }
    }
    Ok(words.join(" "))
}

/// The Osprey of the formulas under proof, or nothing when `source` is Osprey already.
pub(super) fn osprey(source: &str) -> Result<Option<String>, String> {
    if !source.starts_with("/-!") {
        return Ok(None);
    }
    let code = uncommented(source);
    let (_, rest) = code
        .split_once("namespace synth.")
        .ok_or("a formula file needs a synth namespace")?;
    let module = rest.split_whitespace().next().unwrap_or_default();
    let (rest, _) = rest
        .split_once("end synth.")
        .ok_or("a formula file must end its namespace")?;
    let mut text = format!("namespace synth\n\nmodule {module}\n");
    for definition in rest.split("\ndef ").skip(1) {
        let (head, body) = definition
            .split_once(":=")
            .ok_or("a formula needs a body")?;
        let (name, given) = head.split_once(' ').ok_or("a formula needs parameters")?;
        if !signatures(module)?.iter().any(|(each, _, _)| *each == name) {
            continue;
        }
        let names = given
            .split('(')
            .skip(1)
            .filter_map(|group| group.split_once(':'))
            .flat_map(|(names, _)| names.split_whitespace())
            .collect::<Vec<_>>();
        text += &format!(
            "    export {name} ({}) = {}\n",
            names.join(", "),
            arithmetic(body)?
        );
    }
    Ok(Some(text))
}
