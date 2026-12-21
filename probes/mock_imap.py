#!/usr/bin/env python3
"""Loopback-only, deterministic Gmail-IMAP subset for issue 260 visual testing.
The server returns current labels on every FETCH; only the client's cached copy can be stale.
"""
import argparse, datetime as dt, email.utils, imaplib, json, re, shlex, socketserver, ssl, threading
from pathlib import Path
import time, os

PORT = 19995
ROOT = Path(__file__).resolve().parent
CAPS = 'IMAP4rev1 UIDPLUS X-GM-EXT-1'
FOLDERS = {'INBOX': '\\Inbox', '[Gmail]/All Mail': '\\All', '[Gmail]/Sent Mail': '\\Sent', '[Gmail]/Drafts': '\\Drafts', '[Gmail]/Trash': '\\Trash', '[Gmail]/Spam': '\\Junk'}
TARGET = 3
MESSAGES = {
    1: ('Morgan Lee', 'morgan@example.com', 'Meeting notes', 'Here are the notes from our planning meeting. Thanks!'),
    2: ('Taylor Reed', 'taylor@example.com', 'Design review', 'The design review is ready for tomorrow.'),
    3: ('Alex Parker', 'alex@example.com', 'Project checkpoint', 'Please mark this sample message done on the other device.'),
    4: ('Sam Rivera', 'sam@example.com', 'Already archived', 'This sample email was already in Done.'),
}
LOCK = threading.Lock()
MESSAGES = {i: (f"Sender {i}", f"sender{i}@example.com", f"Sample {i}", f"Dummy mail {i}") for i in range(1, 7)}
INBOX = {i: i for i in MESSAGES}
NEXT_INBOX_UID = 7
SEEN = set()
BODY_DELAY = 0.0
CHECK_DELAY = 0.0
started = dt.datetime.now(dt.timezone.utc).replace(microsecond=0)

def records(folder):
    with LOCK:
        if folder == 'INBOX':
            return sorted((uid, mid) for mid, uid in INBOX.items())
        return [(100 + mid, mid) for mid in sorted(MESSAGES)] if folder == '[Gmail]/All Mail' else []

def label(mid):
    with LOCK:
        return '\\Inbox' if mid in INBOX else ''

def contents(mid):
    name, address, subject, body = MESSAGES[mid]
    date = started - dt.timedelta(minutes=10 * (4 - mid))
    header = (f'From: {name} <{address}>\r\nTo: QA Mailbox <qa@example.com>\r\nSubject: {subject}\r\nDate: {email.utils.format_datetime(date)}\r\nMessage-ID: <issue260-{mid}@example.com>\r\nMIME-Version: 1.0\r\nContent-Type: text/plain; charset=utf-8\r\nContent-Transfer-Encoding: 7bit\r\n\r\n').encode('ascii')
    return header, (body + '\r\n').encode('ascii'), date

def log(event, **fields):
    print(json.dumps({'time': time.time(), 'event': event, **fields}), flush=True)

def in_set(number, spec, highest):
    for part in spec.split(','):
        bounds = part.split(':')
        try:
            left = highest if bounds[0] == '*' else int(bounds[0]); right = left if len(bounds) == 1 else highest if bounds[-1] == '*' else int(bounds[-1])
        except ValueError:
            continue
        if min(left, right) <= number <= max(left, right): return True
    return False

class Handler(socketserver.StreamRequestHandler):
    selected = None
    def send(self, s):
        self.wfile.write(s.encode('ascii') if isinstance(s, str) else s)
        self.wfile.flush()
    def ok(self, tag, msg='completed'): self.send(f'{tag} OK {msg}\r\n')
    def handle(self):
        global NEXT_INBOX_UID
        self.send(f'* OK [CAPABILITY {CAPS}] Nimbra issue 260 sample server\r\n')
        while True:
            try: line = self.rfile.readline()
            except (OSError, ssl.SSLError): return
            if not line: return
            command = line.decode('utf-8', 'replace').strip()
            parts = command.split(' ', 2)
            if len(parts) < 2: continue
            tag, verb = parts[:2]; arg = parts[2] if len(parts) > 2 else ''
            verb = verb.upper(); uid = False
            if verb == 'UID':
                verb, _, arg = arg.partition(' '); verb = verb.upper(); uid = True
            # No credentials logged. Record protocol operations for reproducibility.
            log('request', folder=self.selected, command=('UID ' if uid else '')+verb, arguments=arg if verb not in ('LOGIN','AUTHENTICATE') else '<dummy sign-in>')
            try:
                if verb == 'CAPABILITY': self.send(f'* CAPABILITY {CAPS}\r\n'); self.ok(tag)
                elif verb == 'LOGIN': self.ok(tag, f'[CAPABILITY {CAPS}] dummy login')
                elif verb in ('LIST','LSUB'):
                    self.send('* LIST (\\HasChildren \\Noselect) "/" "[Gmail]"\r\n')
                    for folder, role in FOLDERS.items(): self.send(f'* LIST (\\HasNoChildren {role}) "/" "{folder}"\r\n')
                    self.ok(tag)
                elif verb in ('SELECT','EXAMINE'):
                    folder = shlex.split(arg)[0]
                    if folder not in FOLDERS: self.send(f'{tag} NO no such dummy folder\r\n'); continue
                    if folder == 'INBOX' and CHECK_DELAY and (ROOT/'show-check-animation.flag').exists():
                        log('visible-check-delay', seconds=CHECK_DELAY); time.sleep(CHECK_DELAY)
                    self.selected = folder; rows = records(folder); next_uid = NEXT_INBOX_UID if folder == 'INBOX' else 107 if folder == '[Gmail]/All Mail' else 1
                    self.send(f'* FLAGS (\\Seen \\Flagged \\Deleted)\r\n* {len(rows)} EXISTS\r\n* 0 RECENT\r\n* OK [UIDVALIDITY {7 if folder == "INBOX" else 8}] UIDs valid\r\n* OK [UIDNEXT {next_uid}] next UID\r\n* OK [PERMANENTFLAGS (\\Seen \\Flagged \\Deleted)] flags\r\n'); self.ok(tag,'[READ-WRITE] selected')
                elif verb == 'STATUS':
                    folder = shlex.split(arg)[0]; rows=records(folder); next_uid=NEXT_INBOX_UID if folder=='INBOX' else 107 if folder=='[Gmail]/All Mail' else 1
                    vals={'MESSAGES':str(len(rows)),'UNSEEN':str(sum(mid not in SEEN for _, mid in rows)),'UIDNEXT':str(next_uid),'UIDVALIDITY':'7' if folder=='INBOX' else '8','RECENT':'0','HIGHESTMODSEQ':'1'}
                    want=re.search(r'\((.*?)\)',arg).group(1).upper().split(); status=' '.join(f'{key} {vals.get(key,"0")}' for key in want)
                    self.send(f'* STATUS "{folder}" ({status})\r\n'); self.ok(tag)
                elif verb == 'SEARCH':
                    rows=records(self.selected); spec=re.search(r'\bUID\s+([0-9:*,]+)',arg,re.I)
                    ids=[int(x) for x in re.findall(r'<issue260-(\d+)@example\.com>',arg,re.I)]
                    chosen=[]
                    for seq,(u,mid) in enumerate(rows,1):
                        if spec and not in_set(u,spec.group(1),max([r[0] for r in rows],default=0)): continue
                        if ids and mid not in ids:continue
                        if 'UNSEEN' in arg.upper() and mid in SEEN: continue
                        chosen.append(u if uid else seq)
                    self.send('* SEARCH'+(' '+' '.join(map(str,chosen)) if chosen else '')+'\r\n'); self.ok(tag)
                elif verb == 'FETCH':
                    spec, _, attrs=arg.partition(' '); attrs=attrs.upper(); rows=records(self.selected)
                    for seq,(u,mid) in enumerate(rows,1):
                        if not in_set(u if uid else seq,spec,max([r[0] for r in rows],default=0) if uid else len(rows)):continue
                        h,b,date=contents(mid); fields=[]
                        if uid or 'UID' in attrs: fields.append(f'UID {u}'.encode())
                        if 'FLAGS' in attrs: fields.append(b'FLAGS (\\Seen)' if mid in SEEN else b'FLAGS ()')
                        if 'INTERNALDATE' in attrs:fields.append(f'INTERNALDATE "{date.strftime("%d-%b-%Y %H:%M:%S +0000")}"'.encode())
                        if 'X-GM-LABELS' in attrs: fields.append(f'X-GM-LABELS ({label(mid)})'.encode())
                        if 'BODYSTRUCTURE' in attrs:fields.append(f'BODYSTRUCTURE ("TEXT" "PLAIN" ("CHARSET" "UTF-8") NIL NIL "7BIT" {len(b)} 1)'.encode())
                        def literal(name,data):return name.encode()+f' {{{len(data)}}}\r\n'.encode()+data
                        if 'BODY.PEEK[HEADER.FIELDS' in attrs or 'BODY[HEADER.FIELDS' in attrs:fields.append(literal('BODY[HEADER.FIELDS (FROM TO CC DATE)]',h))
                        elif 'BODY.PEEK[HEADER]' in attrs or 'BODY[HEADER]' in attrs:fields.append(literal('BODY[HEADER]',h))
                        if 'BODY.PEEK[TEXT]' in attrs or 'BODY[TEXT]' in attrs: fields.append(literal('BODY[TEXT]<0>' if '<0.' in attrs else 'BODY[TEXT]',b))
                        if 'BODY.PEEK[]' in attrs or 'BODY[]' in attrs:
                            if mid == 4 and self.selected == '[Gmail]/All Mail' and BODY_DELAY:
                                log('background-body-delay', seconds=BODY_DELAY); time.sleep(BODY_DELAY)
                            fields.append(literal('BODY[]',h+b))
                        if 'RFC822.SIZE' in attrs:fields.append(f'RFC822.SIZE {len(h+b)}'.encode())
                        if 'RFC822' in attrs and 'RFC822.SIZE' not in attrs:fields.append(literal('RFC822',h+b))
                        if fields: self.send(f'* {seq} FETCH ('.encode()+b' '.join(fields)+b')\r\n')
                    self.ok(tag)
                elif verb == 'STORE' and uid and 'FLAGS' in arg.upper() and 'X-GM-LABELS' not in arg.upper():
                    spec = arg.split()[0]; rows = records(self.selected)
                    matches = [mid for u, mid in rows if in_set(u, spec, max([r[0] for r in rows], default=0))]
                    with LOCK:
                        if '+FLAGS' in arg.upper() and '\Seen' in arg:
                            SEEN.update(matches)
                        elif '-FLAGS' in arg.upper() and '\Seen' in arg:
                            SEEN.difference_update(matches)
                    self.ok(tag)
                elif verb == 'STORE' and uid and 'X-GM-LABELS' in arg.upper():
                    spec=arg.split()[0]; rows=records(self.selected); matches=[mid for u,mid in rows if in_set(u,spec,max([r[0] for r in rows],default=0))]
                    if '-X-GM-LABELS' in arg.upper() and any(mid in (1, 2) for mid in matches) and not (ROOT/'allow-retry.flag').exists():
                        if os.environ.get('NIMBRA_FIXTURE_STALE_UID'):
                            # A concurrent expunge and reinsert changes the UIDs before STORE.
                            # UID STORE on a now-absent UID is a successful no-op.
                            with LOCK:
                                for mid in matches:
                                    INBOX[mid] = NEXT_INBOX_UID
                                    NEXT_INBOX_UID += 1
                                snapshot = sorted(INBOX.items())
                            log('stale-uid-store-no-op', messages=matches, inbox=snapshot)
                            self.ok(tag); continue
                        log('temporary-refusal', messages=matches)
                        self.send(f'{tag} NO [THROTTLED] Too many requests\r\n'); continue
                    with LOCK:
                        if '-X-GM-LABELS' in arg.upper():
                            for mid in matches: INBOX.pop(mid, None)
                        elif '+X-GM-LABELS' in arg.upper():
                            for mid in matches:
                                if mid not in INBOX:
                                    INBOX[mid] = NEXT_INBOX_UID; NEXT_INBOX_UID += 1
                        snapshot=sorted(INBOX.items())
                    log('other-device-label-change', messages=matches, inbox=snapshot)
                    self.ok(tag)
                elif verb in ('NOOP','CHECK','CLOSE','UNSELECT'): self.ok(tag)
                elif verb == 'LOGOUT': self.send('* BYE dummy logout\r\n'); self.ok(tag); return
                else: self.send(f'{tag} BAD unsupported fixture command\r\n')
            except Exception as e:
                log('error', command=verb, error=str(e)); self.send(f'{tag} BAD fixture error\r\n')

class Server(socketserver.ThreadingTCPServer):
    allow_reuse_address=True
    daemon_threads=True
    def get_request(self):
        sock, addr=super().get_request()
        return self.context.wrap_socket(sock, server_side=True),addr

def serve():
    context=ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    cert=ROOT/'certs'
    context.load_cert_chain(cert/'server.pem',cert/'server.key')
    with Server(('127.0.0.1',PORT),Handler) as server:
        server.context=context
        log('ready',inbox=sorted(INBOX));server.serve_forever()

def remote(action):
    cert=ROOT/'certs'/'ca.pem';ctx=ssl.create_default_context(cafile=str(cert))
    with imaplib.IMAP4_SSL('127.0.0.1',PORT,ssl_context=ctx) as client:
        client.login('qa@example.com','dummy-local-fixture-password')
        client.select('[Gmail]/All Mail')
        if action in ('archive','restore'):
            op='-X-GM-LABELS' if action=='archive' else '+X-GM-LABELS'
            typ,data=client.uid('STORE',str(100+TARGET),op,r'(\Inbox)')
            assert typ=='OK', (typ,data)
        client.select('INBOX',readonly=True)
        typ,data=client.uid('SEARCH',None,'HEADER','Message-ID',f'"<issue260-{TARGET}@example.com>"')
        print(f'Canonical dummy Inbox target UID: {data[0].decode() or "absent"}')
        client.select('[Gmail]/All Mail',readonly=True)
        print('Canonical dummy All Mail target:',client.uid('FETCH',str(100+TARGET),'(UID X-GM-LABELS)')[1])

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('action',choices=['serve','archive','restore','status']);p.add_argument('--body-delay',type=float,default=0);p.add_argument('--check-delay',type=float,default=0);a=p.parse_args()
    BODY_DELAY=a.body_delay
    CHECK_DELAY=a.check_delay
    serve() if a.action=='serve' else remote(a.action)
