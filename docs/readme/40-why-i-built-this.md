## Why I built this

The contest asks a simple question: would Sam use this on a Monday morning in December? I didn't think another dashboard would answer it. By Monday, Sam already knows something is wrong. What Sam needs is to know what to do about it, why, and by when.

Supply Chain Orchestrator already has the machinery for that part: it raises issues, analyzes them and runs a workflow toward a decision. I wanted to build on it, and I wanted Approve to mean something: the real change, made in Supply Chain Orchestrator's data and kept in a log.

I chose stated rules over an AI model on purpose. A warehouse manager should be able to read why a recommendation was made and check it against the data. The rules run as Embedded Python inside IRIS, and the install needs no key or sign-up.

My other entry, [OcuRush](https://github.com/jbrandtmse/OcuRush), is a playable game on the same scenario.
