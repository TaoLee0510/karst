import subprocess,json
def get(url,data=None):
    cmd=['curl','-s','-m','180','-L',url]
    if data: cmd=['curl','-s','-m','180','-L','--data',data,url]
    return subprocess.run(cmd,capture_output=True,text=True).stdout
def getj(url,data=None): return json.loads(get(url,data))
