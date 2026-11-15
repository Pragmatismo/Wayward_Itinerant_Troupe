"""Background batch studies from a cloned Balance Lab draft; never applies stats."""
from __future__ import annotations

from datetime import datetime, timezone
from pathlib import Path
import queue
import threading
import tkinter as tk
from tkinter import filedialog, messagebox, ttk
from uuid import uuid4


class WorkbenchWindow(tk.Toplevel):
    def __init__(self, parent, baseline, output_base):
        super().__init__(parent)
        self.parent, self.baseline = parent, baseline.clone()
        self.title("Automated balancing · Locust War")
        self.geometry("1150x850")
        self.minsize(950, 720)
        self.configure(bg="#eef1e6")
        self.transient(parent)
        self.closed = self.running = False
        self.events, self.cancel = queue.Queue(), threading.Event()
        self.poll_job = None
        self.report = None
        self.output_paths = None
        self.level_var, self.seeds_var = tk.StringVar(value="4"), tk.StringVar(value="2")
        self.compare_var = tk.BooleanVar(value=True)
        self.output_var = tk.StringVar(value=str(output_base))
        self.status_var = tk.StringVar(value="Ready. This study uses a snapshot of your draft and applies no stat or progression changes.")
        self._build()
        self.protocol("WM_DELETE_WINDOW", self.close)
        self.grab_set()

    def _label(self, parent, text=None, **kw):
        return tk.Label(parent, text=text, bg=parent.cget("bg"), fg="#213d30",
                        font=("DejaVu Sans", 13), **kw)

    def _button(self, parent, text, command):
        return tk.Button(parent, text=text, command=command, bg="#325b40", fg="white", relief="flat",
                         font=("DejaVu Sans", 13, "bold"), padx=12, pady=7)

    def _build(self):
        self._label(self, "AUTOMATED BALANCE STUDY", anchor="w").pack(fill="x", padx=18, pady=(16, 8))
        self._label(self, "Forward-cone combat · No placed apparatus · Two natural water sources\n"
                    "Paired training seeds and separate validation seeds; only affordable units and purchases.",
                    justify="left", anchor="w").pack(fill="x", padx=18, pady=(0, 12))
        controls = tk.Frame(self, bg=self.cget("bg"))
        controls.pack(fill="x", padx=18)
        for label, var, low, high in (("Levels 1–", self.level_var, 1, 20),
                                      ("Seeds per split", self.seeds_var, 1, 30)):
            self._label(controls, label).pack(side="left", padx=(0, 6))
            tk.Spinbox(controls, from_=low, to=high, textvariable=var, width=4,
                       font=("DejaVu Sans", 13)).pack(side="left", padx=(0, 16))
        tk.Checkbutton(controls, text="Compare candidate stats and curve", variable=self.compare_var,
                       bg=self.cget("bg"), fg="#213d30", font=("DejaVu Sans", 13)).pack(side="left")
        folder = tk.Frame(self, bg=self.cget("bg"))
        folder.pack(fill="x", padx=18, pady=10)
        self._label(folder, "Reports folder").pack(side="left", padx=(0, 8))
        tk.Entry(folder, textvariable=self.output_var, font=("DejaVu Sans", 13)).pack(side="left", fill="x", expand=True)
        self._button(folder, "Browse", self._browse).pack(side="left", padx=(8, 0))
        actions = tk.Frame(self, bg=self.cget("bg"))
        actions.pack(fill="x", padx=18, pady=(0, 10))
        self.run_button = self._button(actions, "Run study", self.run)
        self.run_button.pack(side="left")
        self.cancel_button = self._button(actions, "Cancel", self.cancel.set)
        self.cancel_button.configure(state="disabled")
        self.cancel_button.pack(side="left", padx=8)
        self._button(actions, "Close", self.close).pack(side="right")
        self._label(self, textvariable=self.status_var, wraplength=1070, justify="left", anchor="w").pack(fill="x", padx=18, pady=(0, 8))
        self.progress = ttk.Progressbar(self, mode="indeterminate")
        self.progress.pack(fill="x", padx=18, pady=(0, 8))
        body = tk.Frame(self, bg=self.cget("bg"))
        body.pack(fill="both", expand=True, padx=18, pady=(0, 16))
        self.output_text = tk.Text(body, wrap="word", bg="#fffdf3", fg="#213d30", font=("DejaVu Sans", 13),
                                   relief="flat", padx=12, pady=12, state="disabled")
        scrollbar = ttk.Scrollbar(body, command=self.output_text.yview)
        scrollbar.pack(side="right", fill="y")
        self.output_text.pack(fill="both", expand=True)
        self.output_text.configure(yscrollcommand=scrollbar.set)
        self._show("The default is a short four-field study. Larger studies can run thousands of battles and take several minutes or longer. "
                   "Progress appears here while the interface remains responsive.\n\n"
                   "The study compares mixed, species-focused and staggered formations across balanced, specialist and unlock-focused purchase paths. "
                   "Failed campaign paths stop rather than assuming free upgrades or farming.\n\n"
                   "Results include crop health, predator downtime, value per deployment point, difficulty spikes and exact verified winning formations. "
                   "Candidate presets are saved as proposals. Review them before using the Balance Lab’s Load preset and Apply to game controls.")

    def _browse(self):
        path = filedialog.askdirectory(parent=self, title="Choose a folder for study reports")
        if path:
            self.output_var.set(path)

    def _show(self, text):
        self.output_text.configure(state="normal")
        self.output_text.delete("1.0", "end")
        self.output_text.insert("1.0", text)
        self.output_text.configure(state="disabled")

    def run(self):
        if self.running:
            return
        try:
            levels, count = int(self.level_var.get()), int(self.seeds_var.get())
            if not 1 <= levels <= 20 or not 1 <= count <= 30 or not self.output_var.get().strip():
                raise ValueError
        except ValueError:
            messagebox.showerror("Check study settings", "Use 1–20 levels, 1–30 seeds per split and a reports folder.", parent=self)
            return
        baseline = self.baseline.clone()
        compare = self.compare_var.get()
        stamp = datetime.now(timezone.utc).strftime("%Y%m%d-%H%M%S")
        output = Path(self.output_var.get()).expanduser()/f"study-{stamp}-{uuid4().hex[:6]}"
        self.running = True
        self.cancel.clear()
        self.run_button.configure(state="disabled")
        self.cancel_button.configure(state="normal")
        self.progress.start(20)
        self.status_var.set("Running. No rewards, profile edits, apparatus or replay rendering.")
        self._show("Preparing apparatus-free campaign comparisons…")

        def progress(message):
            if self.cancel.is_set():
                raise InterruptedError("Study cancelled")
            self.events.put(("progress", str(message)))

        def worker():
            try:
                from .workbench import run_suite, propose_candidates, write_reports, render_markdown
                candidates = propose_candidates(baseline) if compare else {}
                report = run_suite(baseline, candidates=candidates, levels=tuple(range(1, levels+1)),
                                   seeds=tuple(11+i*12 for i in range(count)),
                                   heldout_seeds=tuple(10001+i*14 for i in range(count)),
                                   progress=progress, cancel=self.cancel)
                if self.cancel.is_set():
                    raise InterruptedError("Study cancelled")
                paths = write_reports(report, output)
                self.events.put(("result", (report, paths, render_markdown(report))))
            except Exception as exc:
                self.events.put(("error", str(exc)))
        threading.Thread(target=worker, name="locust-balance-workbench", daemon=True).start()
        self.poll_job = self.after(80, self._poll)

    def _poll(self):
        self.poll_job = None
        if self.closed:
            return
        try:
            while True:
                event, payload = self.events.get_nowait()
                if event == "progress":
                    self.status_var.set(payload)
                else:
                    self.running = False
                    self.progress.stop()
                    self.run_button.configure(state="normal")
                    self.cancel_button.configure(state="disabled")
                    if event == "result":
                        self.report, self.output_paths, markdown = payload
                        self._show(markdown)
                        self.status_var.set("Study complete. Proposals and verified solutions saved; current settings unchanged. "
                                            + str(next(iter(self.output_paths.values()), "")))
                    else:
                        self.status_var.set("Study stopped. " + payload)
                        self._show(payload)
        except queue.Empty:
            pass
        if self.running:
            self.poll_job = self.after(80, self._poll)

    def close(self, restore_grab=True):
        self.closed = True
        self.cancel.set()
        if self.poll_job is not None:
            self.after_cancel(self.poll_job)
        self.progress.stop()
        self.grab_release()
        self.destroy()
        if restore_grab and self.parent.winfo_exists():
            self.parent.grab_set()
