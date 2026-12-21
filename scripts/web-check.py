"""Exercise a self-contained page, without DNS or a web server."""
import shutil
from playwright.sync_api import expect, sync_playwright

HTML = """
<meta name="viewport" content="width=device-width, initial-scale=1">
<form><label>Nom <input required></label><button>Valider</button></form>
<output></output>
<script>
document.querySelector('form').onsubmit = event => {
  event.preventDefault();
  document.querySelector('output').textContent = document.querySelector('input').value;
};
</script>
"""

with sync_playwright() as pw:
    for engine in (pw.chromium, pw.firefox):
        path = shutil.which("chromium") if engine == pw.chromium else None
        browser = engine.launch(executable_path=path)
        try:
            for width in (390, 1440):
                page = browser.new_page(viewport={"width": width, "height": 844},
                                        has_touch=width == 390, offline=True)
                page.set_default_timeout(5000)
                page.set_content(HTML)
                field = page.get_by_label("Nom")
                field.fill("Léa")
                button = page.get_by_role("button", name="Valider")
                if width == 390:
                    button.tap()
                else:
                    button.click()
                expect(page.locator("output")).to_have_text("Léa")
                field.fill("Zoé")
                field.press("Enter")
                expect(page.locator("output")).to_have_text("Zoé")
                page.close()
                print(engine.name, width, "OK")
        finally:
            browser.close()
