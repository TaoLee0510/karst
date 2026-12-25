import subprocess,time,random
def get(u,tries=8):
    for t in range(tries):
        p=subprocess.run(['curl','-s','-L','--max-time','90','-w','\n%{http_code}',u],capture_output=True)
        body,_,code=p.stdout.rpartition(b'\n')
        if code==b'200': return body
        time.sleep(2+3*t+random.random()*3)
    raise RuntimeError('fail '+code.decode()+' '+u[:200])
