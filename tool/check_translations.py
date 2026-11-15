import json
import sys
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
L10N = ROOT / "lib" / "l10n"


def load_catalog(path: Path) -> tuple[str, set[str]]:
    catalog = json.loads(path.read_text(encoding="utf-8"))
    locale = catalog.get("@@locale")
    keys = {key for key in catalog if not key.startswith("@")}
    if not isinstance(locale, str) or not locale:
        raise ValueError(f"{path.name} has no @@locale")
    return locale, keys


def main() -> int:
    files = sorted(L10N.glob("app_*.arb"))
    if not files:
        print("No ARB catalogs found", file=sys.stderr)
        return 1

    catalogs: dict[str, set[str]] = {}
    for path in files:
        try:
            locale, keys = load_catalog(path)
        except (OSError, json.JSONDecodeError, ValueError) as error:
            print(f"{path.name}: {error}", file=sys.stderr)
            return 1
        expected_locale = path.stem.removeprefix("app_")
        if locale != expected_locale:
            print(
                f"{path.name}: locale is {locale!r}, expected {expected_locale!r}",
                file=sys.stderr,
            )
            return 1
        catalogs[locale] = keys

    base = catalogs.get("en")
    if base is None:
        print("Missing app_en.arb base catalog", file=sys.stderr)
        return 1

    failed = False
    for locale, keys in sorted(catalogs.items()):
        missing = sorted(base - keys)
        extra = sorted(keys - base)
        generated = L10N / f"app_localizations_{locale}.dart"
        if missing:
            print(f"{locale}: missing {len(missing)} keys: {', '.join(missing)}")
            failed = True
        if extra:
            print(f"{locale}: has {len(extra)} keys absent from English: {', '.join(extra)}")
            failed = True
        if not generated.is_file():
            print(f"{locale}: generated localization file is missing: {generated.name}")
            failed = True

    if failed:
        return 1

    print(f"Translation parity passed: {len(base)} keys across {len(catalogs)} locales")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
