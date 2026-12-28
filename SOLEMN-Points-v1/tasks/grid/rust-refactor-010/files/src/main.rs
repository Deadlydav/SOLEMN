mod onboard;

use std::process::ExitCode;

fn main() -> ExitCode {
    let args: Vec<String> = std::env::args().collect();
    if args.len() < 3 {
        eprintln!("usage: onboard <input-file> <output-dir>");
        return ExitCode::from(2);
    }
    match onboard::process_submission(&args[1], &args[2]) {
        Ok(status) => {
            println!("{}", status);
            ExitCode::SUCCESS
        }
        Err(err) => {
            eprintln!("error: {}", err);
            ExitCode::FAILURE
        }
    }
}
