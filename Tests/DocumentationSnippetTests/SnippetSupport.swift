import SwiftyShell

/// The shell context a snippet receives from the text around it, for snippet files whose imports
/// must match a sample that does not import SwiftyShell itself.
typealias SnippetShell = ShellContext
