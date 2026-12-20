/// The fixed strings of the screen's shell. The changes-stopped banner has two sentences: shell.banner.stopped, where the instance
/// has a saved copy (a Docker install, which has a reset), and shell.banner.stopped-no-reset, where it has none (an IPM install):
/// the second says to install again on a clean instance and fits on one line at 1024 px.
Class OcuDocket.Text.Shell Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "shell";

Parameter Step = "0";

XData Entries [ MimeType = application/json ]
{
    {
        "shell.header.as-of": "Data as of {date}",
        "shell.header.home": "OcuDocket, home",
        "shell.header.starts-fresh": "Demo resets",
        "shell.header.not-due": "10 minutes after a change",
        "shell.banner.stopped-lead": "Changes stopped.",
        "shell.banner.stopped": "An action could not be completed or put back. A reset starts changes again.",
        "shell.banner.stopped-no-reset": "An action could not be completed or put back. Install again on a clean instance.",
        "shell.banner.fresh": "The list has started fresh. Earlier decisions and the decision log are cleared.",
        "shell.banner.not-available": "That page is not available now. This is the decision list.",
        "shell.frame.skip": "Skip to the decision list",
        "shell.frame.loading": "Loading the decision list\u2026",
        "shell.frame.narrow": "This screen is designed for a tablet on its side or a laptop. In a narrower window it wraps.",
        "shell.frame.guide": "Guide",
        "shell.view.home": "Decision list",
        "shell.failure.try-again": "Try again",
        "shell.failure.message": "OcuDocket could not load or do that.",
        "shell.failure.no-answer": "The decision log shows whether your action was applied.",
        "shell.failure.open-log": "Open the decision log",
        "shell.in-place.loading": "Loading\u2026",
        "shell.banner.close": "Close",
        "shell.sign-in.enter-demo": "Enter the demo",
        "shell.sign-in.title": "Sign in to OcuDocket",
        "shell.sign-in.about": "OcuDocket turns the warehouse's data in Supply Chain Orchestrator into a short list of decisions, each with its figures, its options and a deadline.",
        "shell.sign-in.name": "Name",
        "shell.sign-in.password": "Password",
        "shell.sign-in.show": "Show",
        "shell.sign-in.hide": "Hide",
        "shell.sign-in.submit": "Sign in",
        "shell.sign-in.readme": "Use the account from the README.",
        "shell.sign-in.demo-line": "This is the shared online demo. One button signs you in as \"Demo visitor\".",
        "shell.sign-in.checking": "Signing in\u2026",
        "shell.sign-in.refused": "That name or password is not right. Check the account in the README and try again.",
        "shell.sign-in.refused-demo": "That name or password is not right.",
        "shell.sign-in.ended": "Your session ended. Sign in again. Nothing was changed.",
        "shell.sign-in.ended-action": "Your session ended. Sign in again.",
        "shell.sign-in.signed-out": "You signed out.",
        "shell.sign-out.link": "Sign out",
        "shell.demo.visitor-name": "Demo visitor",
        "shell.brand.ocu": "Ocu",
        "shell.brand.docket": "Docket"
    }
}

}
