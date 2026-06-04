#!/usr/bin/env python3
"""
🩺 Codex Bug Doctor — LinkedIn Demo
Automatically diagnoses and fixes bugs using the OpenAI Codex SDK.

Usage:
    python bug_doctor.py
    python bug_doctor.py --file path/to/your_script.py
"""

import sys
import difflib
import argparse
from pathlib import Path

# ── dependency check ──────────────────────────────────────────────────────────
try:
    from rich.console import Console
    from rich.panel import Panel
    from rich.syntax import Syntax
    from rich.progress import Progress, SpinnerColumn, TextColumn
    from rich.rule import Rule
    from rich.text import Text
except ImportError:
    print("Missing dependency.  Run:  pip install -r requirements.txt")
    sys.exit(1)

try:
    from openai_codex import Codex, Sandbox
except ImportError:
    print("Missing dependency.  Run:  pip install openai-codex")
    sys.exit(1)

# ─────────────────────────────────────────────────────────────────────────────

console = Console()

DOCTOR_PROMPT = """\
You are a meticulous senior Python engineer performing a code review.

Task
----
1. Open and carefully read the file `{filepath}`.
2. Identify EVERY bug — logic errors, wrong operators, off-by-one issues,
   assignment vs. comparison mistakes, wrong slice steps, etc.
3. Fix ALL bugs directly in the file. Do not skip any.
4. After fixing, respond with a numbered list of every bug you found and
   exactly how you fixed it.  Keep each item concise (one sentence).

Be exhaustive.  The file has at least 5 bugs."""


# ── UI helpers ───────────────────────────────────────────────────────────────

def banner() -> None:
    console.print()
    console.print(Panel.fit(
        "[bold red]🩺  Codex Bug Doctor[/bold red]\n"
        "[dim]Automated code surgery powered by the OpenAI Codex SDK[/dim]",
        border_style="red",
        padding=(1, 8),
    ))
    console.print()


def display_code(path: Path, title: str, border: str = "yellow") -> str:
    code = path.read_text()
    syntax = Syntax(code, "python", theme="monokai", line_numbers=True)
    console.print(Panel(syntax, title=f"[bold]{title}[/bold]", border_style=border))
    return code


def display_diff(original: str, fixed: str) -> None:
    diff_lines = list(difflib.unified_diff(
        original.splitlines(keepends=True),
        fixed.splitlines(keepends=True),
        fromfile="data_analyzer.py  (before)",
        tofile="data_analyzer.py  (after)",
        lineterm="",
    ))
    if not diff_lines:
        console.print("[yellow]⚠  No file changes detected.  "
                      "Codex may have described fixes without writing them.[/yellow]")
        return
    diff_text = "\n".join(diff_lines)
    syntax = Syntax(diff_text, "diff", theme="monokai")
    console.print(Panel(
        syntax,
        title="[bold cyan]📝 Surgical Diff  (unified format)[/bold cyan]",
        border_style="cyan",
    ))


# ── core logic ────────────────────────────────────────────────────────────────

def run_codex(filepath: Path) -> str:
    """Start a Codex agent thread and return the doctor's report."""
    prompt = DOCTOR_PROMPT.format(filepath=str(filepath))

    with Codex() as codex:
        thread = codex.thread_start(
            model="codex-mini-latest",
            sandbox=Sandbox.workspace_write,
        )
        result = thread.run(prompt)
        return result.final_response


def main() -> None:
    parser = argparse.ArgumentParser(description="🩺 Codex Bug Doctor")
    parser.add_argument(
        "--file", "-f",
        default="demo/data_analyzer.py",
        help="Path to the Python file you want Codex to heal (default: demo/data_analyzer.py)",
    )
    args = parser.parse_args()

    patient = Path(args.file)
    if not patient.exists():
        console.print(f"[red]Error:[/red] File not found — {patient}")
        sys.exit(1)

    banner()

    # ── step 1: admit the patient ──
    console.print(f"[bold yellow]📋 Patient Check-In[/bold yellow]")
    console.print(f"   File   : [cyan]{patient}[/cyan]")
    console.print(f"   Status : [red]⚠️  Multiple bugs suspected[/red]")
    console.print()
    original_code = display_code(patient, "🔴 BEFORE — The Patient (Buggy Code)")

    # ── step 2: call Codex ──
    console.print()
    console.print(Rule("[bold cyan]🔬 Initiating surgery…[/bold cyan]", style="cyan"))
    console.print()

    with Progress(
        SpinnerColumn(),
        TextColumn("[progress.description]{task.description}"),
        console=console,
        transient=True,
    ) as progress:
        progress.add_task("[cyan]Codex is operating on your code…", total=None)
        report = run_codex(patient)

    # ── step 3: doctor's report ──
    console.print()
    console.print(Panel(
        Text(report),
        title="[bold green]📋 Doctor's Report[/bold green]",
        border_style="green",
        padding=(1, 2),
    ))

    # ── step 4: show result & diff ──
    console.print()
    fixed_code = patient.read_text()
    display_code(patient, "🟢 AFTER — The Healed Code", border="green")
    console.print()
    display_diff(original_code, fixed_code)

    # ── step 5: discharge ──
    console.print()
    console.print(Panel(
        "[bold green]✅  Surgery complete!  Patient fully recovered.[/bold green]\n\n"
        "[dim]Try it on your own files:  python bug_doctor.py --file your_script.py[/dim]\n"
        "[dim]Powered by OpenAI Codex SDK  ·  github.com/openai/codex[/dim]",
        border_style="green",
        padding=(1, 4),
    ))
    console.print()


if __name__ == "__main__":
    main()
