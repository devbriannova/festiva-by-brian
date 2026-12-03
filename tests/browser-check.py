# Guest-mode browser regression test; intentionally runs with no credentials.
# Requires: pip install playwright; python -m playwright install chromium
from http.server import SimpleHTTPRequestHandler,ThreadingHTTPServer
from pathlib import Path
from threading import Thread
from playwright.sync_api import sync_playwright
import json,time
ROOT=Path(__file__).resolve().parents[1];PREVIEW=ROOT/'tests'/'browser-previews';PREVIEW.mkdir(exist_ok=True)
class Handler(SimpleHTTPRequestHandler):
 def __init__(self,*a,**kw):super().__init__(*a,directory=str(ROOT/'public'),**kw)
 def log_message(self,*a):pass
 def do_GET(self):
  if self.path.startswith('/api/'):
   data={'configured':False,'url':'','anonKey':'','environment':'sandbox'} if self.path.startswith('/api/config') else {'error':'Database is not configured.'}
   self.send_response(200 if 'config' in self.path else 503);self.send_header('Content-Type','application/json');self.end_headers();self.wfile.write(json.dumps(data).encode());return
  return super().do_GET()
 def do_POST(self):self.send_response(503);self.send_header('Content-Type','application/json');self.end_headers();self.wfile.write(b'{"error":"Database is not configured."}')
server=ThreadingHTTPServer(('127.0.0.1',8765),Handler);Thread(target=server.serve_forever,daemon=True).start()
results=[]
with sync_playwright() as p:
 browser=p.chromium.launch(headless=True,args=['--no-sandbox'])
 for width,height in [(360,900),(390,980),(768,1024),(1440,1100)]:
  ctx=browser.new_context(viewport={'width':width,'height':height},device_scale_factor=1,accept_downloads=True)
  page=ctx.new_page();errors=[];page.on('pageerror',lambda e:errors.append(str(e)))
  page.goto('http://127.0.0.1:8765',wait_until='networkidle');page.locator('[data-action="skip-intro"]').click();page.wait_for_timeout(850)
  assert page.locator('h1').inner_text().startswith('A little wonder.')
  assert 'Vercel' in page.locator('#connection').inner_text()
  for route in ['home','explore','cart','checkout','studio','account','admin','page/privacy']:
   page.evaluate('(h)=>location.hash=h','#'+route);page.wait_for_timeout(180)
   overflow=page.evaluate('document.documentElement.scrollWidth > innerWidth')
   assert not overflow,f'{width} {route} has horizontal overflow'
   assert page.locator('#main').inner_text().strip(),f'{route} blank'
   results.append({'viewport':width,'route':route,'overflow':False,'runtime_errors':list(errors)})
  page.evaluate("location.hash='#studio'");page.wait_for_timeout(200)
  page.locator('#studio-name').fill('DEV BRIAN');page.locator('#studio-message').fill('Make Every Moment Worth Celebrating.')
  with page.expect_download() as download:page.locator('[data-action="export-studio"]').click()
  download.value.save_as(str(PREVIEW/f'studio-export-{width}.png'))
  if width==1440:
   page.evaluate('scrollTo(0,0)');page.screenshot(path=str(PREVIEW/'FESTIVA-studio-desktop.png'),full_page=False)
  page.evaluate("location.hash='#home'");page.wait_for_timeout(350)
  if width in (390,1440):page.screenshot(path=str(PREVIEW/f'FESTIVA-{"mobile" if width==390 else "desktop"}.png'),full_page=False)
  page.locator('[data-action="search"]').click();page.locator('#instant-search').fill('planner');page.wait_for_function("document.querySelector('#search-results').textContent.includes('Database is not configured.')");assert 'Database is not configured.' in page.locator('#search-results').inner_text();page.locator('[data-action="close-modal"]').first.click()
  page.evaluate("location.hash='#account'");page.wait_for_timeout(200);page.locator('#auth-email').fill('browser-test@example.invalid');page.locator('#auth-password').fill('only-a-browser-test');page.locator('form[data-form="auth"] .button').click();assert 'Connect Supabase' in page.locator('#toasts').inner_text()
  assert not errors,errors
  # Verify offline fallback only after the service worker has activated.
  page.evaluate('navigator.serviceWorker.ready');page.wait_for_timeout(300);page.reload(wait_until='networkidle');ctx.set_offline(True);page.reload(wait_until='domcontentloaded');assert 'No orders or payments are completed offline.' in page.locator('body').inner_text();ctx.set_offline(False)
  results.append({'viewport':width,'offline_fallback':True,'studio_png_export':True,'runtime_errors':errors})
  ctx.close()
 browser.close()
server.shutdown();(ROOT/'tests/browser-results.json').write_text(json.dumps(results,indent=2));print('PASS',len(results),'browser checks at 360, 390, 768 and 1440 px; preview images captured.')
