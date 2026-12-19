/**
 * Pure arrow movement.
 *
 * Pi's built-in `tui.editor.cursorUp` / `cursorDown` fall back to browsing
 * prompt history when the cursor is on the first/last visual line. That makes
 * it easy to accidentally recall history when you just want to move up.
 *
 * This extension overrides the editor so that the cursorUp / cursorDown
 * actions (by default `up`/`down`, plus whatever you bind in
 * keybindings.json) ONLY move the cursor / jump to line start or end.
 * History stays available through the dedicated `tui.editor.historyPrevious`
 * and `tui.editor.historyNext` actions (e.g. `ctrl+up` / `ctrl+down`).
 */
import { CustomEditor, type ExtensionAPI } from "@earendil-works/pi-coding-agent";

/** Runtime view of the private internals we need. */
interface EditorInternals {
	state: { lines: string[]; cursorLine: number; cursorCol: number };
	keybindings: { matches(data: string, action: string): boolean };
	isShowingAutocomplete(): boolean;
	isOnFirstVisualLine(): boolean;
	isOnLastVisualLine(): boolean;
	moveCursor(deltaLine: number, deltaCol: number): void;
	moveToLineStart(): void;
	moveToLineEnd(): void;
}

class PureArrowEditor extends CustomEditor {
	handleInput(data: string): void {
		const self = this as unknown as EditorInternals;

		// Let the autocomplete popup keep using up/down to pick a completion.
		if (!self.isShowingAutocomplete()) {
			if (self.keybindings.matches(data, "tui.editor.cursorUp")) {
				this.moveUpWithoutHistory();
				return;
			}
			if (self.keybindings.matches(data, "tui.editor.cursorDown")) {
				this.moveDownWithoutHistory();
				return;
			}
		}

		// Everything else (interrupt, exit, app actions, historyPrevious/Next,
		// text editing, ...) keeps its normal behavior.
		super.handleInput(data);
	}

	private moveUpWithoutHistory(): void {
		const self = this as unknown as EditorInternals;
		if (self.isOnFirstVisualLine()) {
			// Top of the input: just go to column 0, never recall history.
			if (self.state.cursorCol > 0) self.moveToLineStart();
		} else {
			self.moveCursor(-1, 0);
		}
	}

	private moveDownWithoutHistory(): void {
		const self = this as unknown as EditorInternals;
		if (self.isOnLastVisualLine()) {
			// Bottom of the input: go to end of line, never recall history.
			const line = self.state.lines[self.state.cursorLine] ?? "";
			if (self.state.cursorCol < line.length) self.moveToLineEnd();
		} else {
			self.moveCursor(1, 0);
		}
	}
}

export default function (pi: ExtensionAPI) {
	pi.on("session_start", (_event, ctx) => {
		ctx.ui.setEditorComponent((tui, theme, kb) => new PureArrowEditor(tui, theme, kb));
	});
}
