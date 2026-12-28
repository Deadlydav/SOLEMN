use std::fs;
use std::io::Write;
use std::path::Path;

#[derive(Default)]
pub struct Submission {
    pub name: String,
    pub email: String,
    pub company: String,
    pub employees: String,
    pub notes: String,
}

pub fn parse(text: &str) -> Submission {
    let mut s = Submission::default();
    for line in text.lines() {
        let line = line.trim();
        if line.is_empty() || line.starts_with('#') {
            continue;
        }
        if let Some(idx) = line.find(':') {
            let key = line[..idx].trim().to_lowercase();
            let val = line[idx + 1..].trim().to_string();
            match key.as_str() {
                "name" => s.name = val,
                "email" => s.email = val,
                "company" => s.company = val,
                "employees" => s.employees = val,
                "notes" => s.notes = val,
                _ => {}
            }
        }
    }
    s
}

pub fn process_submission(input: &str, outdir: &str) -> Result<String, String> {
    let text = fs::read_to_string(input).map_err(|e| format!("cannot read {}: {}", input, e))?;
    let s = parse(&text);
    let mut errors: Vec<String> = Vec::new();

    let n = s.name.trim().to_string();
    if n.is_empty() {
        errors.push("name: required".to_string());
    } else {
        if n.len() < 2 {
            errors.push("name: too short".to_string());
        } else {
            if n.len() > 60 {
                errors.push("name: too long".to_string());
            }
        }
    }

    let em = s.email.trim().to_string();
    if em.is_empty() {
        errors.push("email: required".to_string());
    } else {
        if em.len() < 5 {
            errors.push("email: too short".to_string());
        } else {
            if em.len() > 100 {
                errors.push("email: too long".to_string());
            } else {
                let parts: Vec<&str> = em.split('@').collect();
                if parts.len() != 2 || parts[1].is_empty() || !parts[1].contains('.') {
                    errors.push("email: invalid".to_string());
                }
            }
        }
    }

    let co = s.company.trim().to_string();
    if co.is_empty() {
        errors.push("company: required".to_string());
    } else {
        if co.len() < 2 {
            errors.push("company: too short".to_string());
        } else {
            if co.len() > 80 {
                errors.push("company: too long".to_string());
            }
        }
    }

    let ep = s.employees.trim().to_string();
    if ep.is_empty() {
        errors.push("employees: required".to_string());
    } else {
        match ep.parse::<u32>() {
            Err(_) => {
                errors.push("employees: invalid".to_string());
            }
            Ok(v) => {
                if v < 1 || v > 100000 {
                    errors.push("employees: out of range".to_string());
                }
            }
        }
    }

    let nt = s.notes.trim().to_string();
    if !nt.is_empty() {
        if nt.len() > 500 {
            errors.push("notes: too long".to_string());
        }
    }

    let status = if errors.is_empty() { "ACCEPTED" } else { "REJECTED" };
    let mut out = String::new();
    out.push_str("STATUS: ");
    out.push_str(status);
    out.push('\n');
    for err in &errors {
        out.push_str(err);
        out.push('\n');
    }
    let dir = Path::new(outdir);
    if !dir.exists() {
        fs::create_dir_all(dir).map_err(|e| format!("cannot create {}: {}", outdir, e))?;
    }
    let target = dir.join("report.txt");
    let mut f = fs::File::create(&target).map_err(|e| format!("cannot write {}: {}", target.display(), e))?;
    f.write_all(out.as_bytes()).map_err(|e| e.to_string())?;
    Ok(status.to_string())
}
