import sys,os,http.server,gzip,re
root=sys.argv[1]; H={}
cur=None
for line in open(os.path.join(root,'_headers')):
    if not line.startswith(' '): cur=line.strip(); H[cur]=[]
    elif line.strip(): H[cur].append(line.strip().split(': ',1))
class S(http.server.SimpleHTTPRequestHandler):
    protocol_version='HTTP/1.1'
    def __init__(s,*a): super().__init__(*a,directory=root)
    def end_headers(s):
        for k,v in H.items():
            if s.path.startswith(k.rstrip('*')):
                for a,b in v:
                    if a!='Strict-Transport-Security': s.send_header(a,b)
        super().end_headers()
    def do_GET(s):
        p=s.translate_path(s.path)
        if os.path.isdir(p): p=os.path.join(p,'index.html')
        code=200
        if not os.path.isfile(p): p=os.path.join(root,'404.html'); code=404
        b=open(p,'rb').read(); t=s.guess_type(p); n=len(b); rg=re.match(r'bytes=(\d+)-(\d*)',s.headers.get('Range','')) if t.startswith('video') else None
        if rg:
            a=int(rg[1]); e=min(n-1,int(rg[2] or n-1)); s.send_response(206); s.send_header('Content-Type',t); s.send_header('Accept-Ranges','bytes'); s.send_header('Content-Range',f'bytes {a}-{e}/{n}'); s.send_header('Content-Length',str(max(0,e-a+1))); s.end_headers()
            try: s.wfile.write(b[a:e+1])
            except (BrokenPipeError,ConnectionResetError): pass
            return
        z=re.search('text|javascript|json|xml',t) and 'gzip' in s.headers.get('Accept-Encoding','')
        if z: b=gzip.compress(b)
        s.send_response(code); s.send_header('Content-Type',t+('; charset=utf-8' if 'text' in t else '')); s.send_header('Content-Length',str(len(b)))
        if t.startswith('video'): s.send_header('Accept-Ranges','bytes')
        if z: s.send_header('Content-Encoding','gzip')
        s.end_headers(); s.wfile.write(b)
    def log_message(s,*a): pass
http.server.ThreadingHTTPServer(('127.0.0.1',int(sys.argv[2])),S).serve_forever()
