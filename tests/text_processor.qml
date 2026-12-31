import Quickshell
import Quickshell.Io
import "services"

ShellRoot {
    TextProcessor { id: processor }
    IpcHandler {
        target: "texttest"
        function run(action: string, consent: bool): void {
            processor.run(action, "hello world", "English", consent);
        }
        function cancel(): void { processor.cancel(""); }
        function status(): string {
            return JSON.stringify({ busy: processor.busy, result: processor.result,
                                    error: processor.error, url: processor.resultUrl });
        }
    }
}
