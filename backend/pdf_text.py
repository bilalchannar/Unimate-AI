"""Run PDF parsing in a disposable child process. Never print source to logs."""
import contextlib
import io
import logging
import sys
from pypdf import PdfReader


def limit_memory():
    """A PDF that unpacks to something huge ends this process, not the server."""
    if sys.platform == 'linux':
        import resource
        with contextlib.suppress(ValueError, OSError):
            resource.setrlimit(resource.RLIMIT_AS, (1024 ** 3, 1024 ** 3))


def extract(data):
    if not data.startswith(b'%PDF-') or b'%%EOF' not in data[-2048:]:
        raise ValueError()
    reader = PdfReader(io.BytesIO(data))
    if reader.is_encrypted or not 1 <= len(reader.pages) <= 100:
        raise ValueError()
    pages = []
    size = 0
    for page in reader.pages:
        text = page.extract_text().strip()
        size += len(text)
        if size > 120000:
            raise ValueError()
        if not text and '/XObject' in (page['/Resources'] if '/Resources' in page else {}):
            raise LookupError()
        pages.append(text)
    if not size:
        raise LookupError()
    return '\n'.join(pages)


if __name__ == '__main__':
    logging.disable(logging.CRITICAL)
    limit_memory()
    try:
        sys.stdout.buffer.write(extract(sys.stdin.buffer.read()).encode())
    except LookupError:
        sys.exit(2)
    except Exception:
        sys.exit(1)
