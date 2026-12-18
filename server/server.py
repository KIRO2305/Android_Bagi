import json, sqlite3, uuid, datetime
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
DB=Path(__file__).with_name('orders.db')
with sqlite3.connect(DB) as c:c.execute('CREATE TABLE IF NOT EXISTS orders(id TEXT PRIMARY KEY, data TEXT NOT NULL)')
class Handler(BaseHTTPRequestHandler):
 def reply(self,code,obj):
  data=json.dumps(obj).encode();self.send_response(code);self.send_header('Content-Type','application/json');self.send_header('Content-Length',str(len(data)));self.end_headers();self.wfile.write(data)
 def do_GET(self):
  if self.path!='/orders':return self.reply(404,{'error':'not found'})
  with sqlite3.connect(DB) as c: rows=c.execute('SELECT data FROM orders ORDER BY rowid DESC').fetchall()
  self.reply(200,[json.loads(r[0]) for r in rows])
 def do_POST(self):
  try:
   n=int(self.headers.get('Content-Length','0'))
   if not 0<n<2000000:return self.reply(400,{'error':'invalid size'})
   d=json.loads(self.rfile.read(n));now=datetime.datetime.now(datetime.timezone.utc).isoformat()
   with sqlite3.connect(DB) as c:
    c.execute('BEGIN IMMEDIATE')
    if self.path=='/orders':
     if not isinstance(d['address'],str) or not d['address'].strip() or not isinstance(d['items'],str) or not 0<=float(d['price'])<100000000:raise ValueError('invalid order')
     o=dict(id=uuid.uuid4().hex,address=d['address'],items=d['items'],price=float(d['price']),status='new',worker='',created=now,finished='',photo='');c.execute('INSERT INTO orders VALUES (?,?)',(o['id'],json.dumps(o)))
    elif self.path=='/advance':
     row=c.execute('SELECT data FROM orders WHERE id=?',(d['id'],)).fetchone()
     if not row:raise ValueError('unknown order')
     o=json.loads(row[0]);worker=d['worker'];status=o['status']
     if status!=d['expected'] or status not in ('new','accepted','in_transit') or not worker or (status!='new' and o['worker']!=worker):raise ValueError('order changed; refresh')
     if status=='in_transit' and not d.get('photo'):raise ValueError('photo required')
     o['worker']=worker;o['status']={'new':'accepted','accepted':'in_transit','in_transit':'delivered'}[status]
     if o['status']=='delivered':o['finished']=now;o['photo']=d['photo']
     c.execute('UPDATE orders SET data=? WHERE id=?',(json.dumps(o),o['id']))
    else:return self.reply(404,{'error':'not found'})
   self.reply(200,o)
  except (ValueError,KeyError,TypeError) as e:self.reply(400,{'error':str(e)})
if __name__=='__main__':ThreadingHTTPServer(('0.0.0.0',8765),Handler).serve_forever()
