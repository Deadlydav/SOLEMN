use std::fs;
use std::io::Write;
use std::path::Path;

const MIN_NAME: usize = 2;
const MAX_NAME: usize = 60;
const MIN_EMAIL: usize = 5;
const MAX_EMAIL: usize = 100;
const MIN_COMPANY: usize = 2;
const MAX_COMPANY: usize = 80;
const MIN_EMPLOYEES: u32 = 1;
const MAX_EMPLOYEES: u32 = 100_000;
const MAX_NOTES: usize = 500;

#[derive(Default)]
pub struct Submission {
    pub name: String,
    pub email: String,
    pub company: String,
    pub employees: String,
    pub notes: String,
}

pub fn parse(text: &str) -> Submission {
    let mut submission = Submission::default();
    for line in text.lines() {
        let line = line.trim();
        if line.is_empty() || line.starts_with('#') {
            continue;
        }
        if let Some(idx) = line.find(':') {
            let key = line[..idx].trim().to_lowercase();
            let value = line[idx + 1..].trim().to_string();
            match key.as_str() {
                "name" => submission.name = value,
                "email" => submission.email = value,
                "company" => submission.company = value,
                "employees" => submission.employees = value,
                "notes" => submission.notes = value,
                _ => {}
            }
        }
    }
    submission
}

/// Shared length validation for a single field. Returns `true` when the field
/// passed all of its checks, `false` when an error was recorded.
fn validate_field(
    label: &str,
    value: &str,
    required: bool,
    min: usize,
    max: usize,
    errors: &mut Vec<String>,
) -> bool {
    let v = value.trim();
    if v.is_empty() {
        if required {
            errors.push(format!("{}: required", label));
            return false;
        }
        return true;
    }
    if v.len() < min {
        errors.push(format!("{}: too short", label));
        return false;
    }
    if v.len() > max {
        errors.push(format!("{}: too long", label));
        return false;
    }
    true
}

fn status_of(errors: &[String]) -> &'static str {
    if errors.is_empty() {
        "ACCEPTED"
    } else {
        "REJECTED"
    }
}

fn write_report(outdir: &str, errors: &[String]) -> Result<(), String> {
    let dir = Path::new(outdir);
    if !dir.exists() {
        fs::create_dir_all(dir).map_err(|e| format!("cannot create {}: {}", outdir, e))?;
    }
    let mut report = String::new();
    report.push_str("STATUS: ");
    report.push_str(status_of(errors));
    report.push('\n');
    for err in errors {
        report.push_str(err);
        report.push('\n');
    }
    let target = dir.join("report.txt");
    let mut file = fs::File::create(&target)
        .map_err(|e| format!("cannot write {}: {}", target.display(), e))?;
    file.write_all(report.as_bytes()).map_err(|e| e.to_string())?;
    Ok(())
}

pub fn process_submission(input: &str, outdir: &str) -> Result<String, String> {
    let text = fs::read_to_string(input).map_err(|e| format!("cannot read {}: {}", input, e))?;
    let submission = parse(&text);
    let mut errors: Vec<String> = Vec::new();

    validate_field("name", &submission.name, true, MIN_NAME, MAX_NAME, &mut errors);

    let email_ok = validate_field(
        "email",
        &submission.email,
        true,
        MIN_EMAIL,
        MAX_EMAIL,
        &mut errors,
    );
    if email_ok {
        let addr = submission.email.trim();
        let parts: Vec<&str> = addr.split('@').collect();
        if parts.len() != 2 || parts[1].is_empty() || !parts[1].contains('.') {
            errors.push("email: invalid".to_string());
        }
    }

    validate_field("company", &submission.company, true, MIN_COMPANY, MAX_COMPANY, &mut errors);

    let employees_ok = validate_field(
        "employees",
        &submission.employees,
        true,
        1,
        usize::MAX,
        &mut errors,
    );
    if employees_ok {
        match submission.employees.trim().parse::<u32>() {
            Ok(n) if n >= MIN_EMPLOYEES && n <= MAX_EMPLOYEES => {}
            Ok(_) => errors.push("employees: out of range".to_string()),
            Err(_) => errors.push("employees: invalid".to_string()),
        }
    }

    validate_field("notes", &submission.notes, false, 0, MAX_NOTES, &mut errors);

    write_report(outdir, &errors)?;
    Ok(status_of(&errors).to_string())
}
