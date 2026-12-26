use nonempty::NonEmpty;

use crate::subshell::tool_call::ToolCallForShell;

pub fn to_conc(sequence: NonEmpty<ToolCallForShell>) -> NonEmpty<conc::Executable> {
    sequence.map(Into::into)
}
