"""Playwright driver for Paperless-ngx's Angular UI only."""
from pathlib import Path
import time
from playwright.sync_api import sync_playwright
url='http://127.0.0.1:18640'
t=time.monotonic_ns()
with sync_playwright() as p:
    exe=next((Path.home()/'Library/Caches/ms-playwright/chromium_headless_shell-1228').glob('*/chrome-headless-shell'),None)
    if not exe: exe=next(Path('.lab/browsers').glob('chromium_headless_shell-*/*/chrome-headless-shell')).resolve()
    b=p.chromium.launch(executable_path=str(exe),headless=True)
    print('Chromium',b.version,flush=True)
    page=b.new_page(viewport={'width':1280,'height':810})
    page.route('**/*',lambda route: route.continue_() if route.request.url.startswith(url+'/') else route.abort())
    page.goto(url+'/')
    print(page.title(),page.url,flush=True)
    page.locator('input[type=password]').wait_for(timeout=8000)
    page.locator('input[name=login],input[name=username]').first.fill(Path('.lab/user').read_text().strip())
    page.locator('input[type=password]').fill(Path('.lab/secret').read_text().strip())
    page.locator('button[type=submit]').first.click()
    page.wait_for_url('**/dashboard**',timeout=15000)
    page.goto(url+'/documents')
    page.get_by_text('invoice-',exact=False).filter(visible=True).first.wait_for(timeout=15000)
    print('browser_ready_ns',time.monotonic_ns()-t,flush=True)
    page.wait_for_timeout(2500)
    page.screenshot(path='evidence/reference.png')
    page.wait_for_timeout(4500)
    b.close()
