import Foundation

final class FileWatcher: ObservableObject {
    private var source: DispatchSourceFileSystemObject?
    private var fileDescriptor: Int32 = -1
    private var url: URL?
    private var onChange: (() -> Void)?
    private var debounceItem: DispatchWorkItem?

    func start(url: URL, onChange: @escaping () -> Void) {
        stop()
        self.url = url
        self.onChange = onChange
        openAndWatch()
    }

    func stop() {
        source?.cancel()
        source = nil
        if fileDescriptor >= 0 {
            close(fileDescriptor)
            fileDescriptor = -1
        }
        debounceItem?.cancel()
        debounceItem = nil
    }

    private func openAndWatch() {
        guard let url else { return }
        let fd = open(url.path, O_EVTONLY)
        guard fd >= 0 else { return }
        fileDescriptor = fd

        let src = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd,
            eventMask: [.write, .delete, .rename, .extend],
            queue: .main
        )
        src.setEventHandler { [weak self] in
            guard let self else { return }
            let flags = self.source?.data ?? []
            if flags.contains(.delete) || flags.contains(.rename) {
                self.source?.cancel()
                self.source = nil
                if self.fileDescriptor >= 0 { close(self.fileDescriptor); self.fileDescriptor = -1 }
                self.scheduleReopen()
            } else {
                self.debouncedFire()
            }
        }
        src.setCancelHandler { [weak self] in
            guard let self else { return }
            if self.fileDescriptor >= 0 {
                close(self.fileDescriptor)
                self.fileDescriptor = -1
            }
        }
        source = src
        src.resume()
    }

    private func scheduleReopen() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            guard let self else { return }
            self.openAndWatch()
            self.debouncedFire()
        }
    }

    private func debouncedFire() {
        debounceItem?.cancel()
        let item = DispatchWorkItem { [weak self] in self?.onChange?() }
        debounceItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05, execute: item)
    }
}
