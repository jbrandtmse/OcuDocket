## Why I built this

The contest asks a simple question: would Sam use this on a Monday morning in December? I didn't think another dashboard would answer it. By Monday, Sam already knows something is wrong. What Sam needs is to know what to do about it, why, and by when.

Supply Chain Orchestrator already has the machinery for that part: it raises issues, analyzes them and runs a workflow toward a decision. I wanted to build on it. OcuDocket turns the warehouse's data into a short list of decisions, each with its figures, its options and a deadline, and every recommendation shows the numbers and the reason behind it.

I also wanted Approve to mean something. When Sam approves, OcuDocket makes the real change in the product's data. If a change fails, it puts back what it already changed, and every decision is logged with its effect before and after. There is no Undo, so the log matters.

I chose stated rules over an AI model on purpose. A warehouse manager should be able to read why a recommendation was made and check it against the data. The rules run as Embedded Python inside IRIS, and the install needs no key or sign-up.
