# Plain Godot PCK 2 archive with original resources
import pathlib,struct,hashlib,sys
def pack(src, target, template=None):
    pad=lambda data:data+b'\0'*(-len(data)%16)
    out=pathlib.Path(target)
    files=[]
    src=pathlib.Path(src)
    for p in sorted(src.rglob('*')):
        if not p.is_file():continue
        rel=p.relative_to(src).as_posix()
        if rel.startswith('.godot/') and 'global_script_class_cache' not in rel and (not rel.startswith('.godot/imported/') or rel.endswith('.md5')):continue
        if rel.endswith(('.uid','.tmp','.log','.png')):continue
        files.append((('res://'+rel).encode(),p.read_bytes()))
    with out.open('wb') as stream:
        if template: stream.write(pad(pathlib.Path(template).read_bytes()))
        base=stream.tell()
        body=b''
        index=b''
        for path,data in files:
            name=pad(path+b'\0')
            index+=struct.pack('<I',len(name))+name+struct.pack('<QQ16sI',len(body),len(data),hashlib.md5(data).digest(),0)
            body+=pad(data)
        header=struct.pack('<4s5IQ64xI',b'GDPC',2,4,3,0,0,base+100+len(index),len(files))
        assert len(header)==100
        stream.write(header+index+body)
        if template:stream.write(struct.pack('<Q4s',stream.tell()-base,b'GDPC'))
    if template:out.chmod(0o755)
pack(*sys.argv[1:])
