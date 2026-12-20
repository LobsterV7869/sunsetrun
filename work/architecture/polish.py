p='architecture.gd'
s=open('base.gd').read()
s=s.replace('for tile in 7:\n\t\tfor stripe','for tile in 3:\n\t\t_paint_lobby(tile,1024+256*tile,1856)\n\tfor tile in 4:\n\t\tfor stripe')
s=s.replace('func _paint_sign(','''func _paint_lobby(tile:int,x:int,y:int):
	# An Art Deco lobby, a dark-glass atrium and apartment entry.
	var paint:Color=[Color("f6dfbf"),Color("253753"),Color("bb6b4e")][tile]
	var pane:Color=[Color("377786"),Color("425e80"),Color("2f3947")][tile]
	var accent:Color=[Color("dd6963"),Color("ebcb8b"),Color("ecdfc7")][tile]
	_rect(x,y,256,128,paint)
	_rect(x,y+112,256,16,paint.darkened(.32))
	for i in 2:
		var a:=x+9+i*174
		_rect(a-3,y+16,71,81,accent)
		_rect(a,y+19,65,75,INSET)
		for j in 2:
			_rect(a+3+j*31,y+22,28,68,pane)
			_rect(a+3+j*31,y+24,28,25,pane.lightened(.21))
			_rect(a+3+j*31,y+49,28,2,INSET)
			_rect(a+3+j*31,y+76,28,14,pane.darkened(.2))
		for j in 9:
			_rect(a+14+4*j,y+58-4*j,8,4,pane.lightened(.27))
	_rect(x+82,y+10,92,118,paint.darkened(.23))
	_rect(x+86,y+15,84,113,INSET)
	for i in 2:
		var a:=x+89+i*40
		_rect(a,y+44,38,81,accent)
		_rect(a+3,y+47,32,67,pane.darkened(.21))
		_rect(a+6,y+48,26,24,pane.lightened(.17))
		_rect(a+6,y+76,26,31,pane)
		_rect(a+(30 if i==0 else 6),y+83,2,18,accent)
	_word(["LOBBY","AXIS","104"][tile] if tile!=1 else "PLAZA",x+128,y+23,2,2,4,accent)
	for j in 2:
		_rect(x,y+2+j*4,256,2,accent)

func _paint_sign(''')
s=s.replace('_word(["LOBBY","AXIS","104"][tile] if tile!=1 else "PLAZA"','_word(["LOBBY","PLAZA","104"][tile]')
s=s.replace('func _shop_floor(','''func _storefront(dist:int,style:int,side:int,n:int,count:int) -> int:
	if dist==3:
		return 12+(style+n+side)%4
	if n==count>>1 and (side==0 or side==2):
		return 16+dist
	if dist==1 and (side==0 or side==2):
		return 21
	if side==2 or ((style+side+n)%5==0 and dist==2):
		return 12+(style+n)%4
	if (n+style+side)%4==1 or (dist==2 and (n+style+side)%2==1):
		return 20+dist
	return (style+n*5+side*4)%12

func _shop_floor(''')
s=s.replace('''			var tile:int=(style+n*5+j*4)%12
			if dist==3 or (dist==2 and (j==2 or j==3) and n==0):
				tile=12+(style+n+j)%4
			var p:=normal*(depth*.5)+right*(step*(n+.5)-width*.5)+Vector3.UP*(h*.5)
			_panel(p,right*(step*.5),Vector3.UP*(h*.5),Color.WHITE,Rect2((tile%8)*256+1,1345+(tile>>3)*128,254,126))''','''			var tile:=_storefront(dist,style,j,n,count)
			var p:=normal*(depth*.5)+right*(step*(n+.5)-width*.5)+Vector3.UP*(h*.5)
			var uv:=Rect2((tile%8)*256+1,1345+(tile>>3)*128,254,126)
			if tile>=20:
				var face:int=[7,1,9][tile-20]
				uv=Rect2((face%4)*512+1,(face>>2)*448+1,126,61)
			elif tile>=16:
				uv=Rect2(1025+(tile-16)*256,1857,254,126)
			_panel(p,right*(step*.5),Vector3.UP*(h*.5),Color.WHITE,uv)''')
s=s.replace('''			if dist!=3 and ((k+style+j)%3!=0):
				var style_x:int=(k*3+style+j)%7''','''			var tile:=_storefront(dist,style,j,k,count)
			if tile<12 and (k+style+j)%3!=0:
				var style_x:int=(k*3+style+j)%4''')
s=s.replace('''			elif dist!=3:
				_panel(p+Vector3.UP*(h*.73)''','''			elif tile>=16 and tile<20:
				var awning:=p+Vector3.UP*(h*.70)+front*.59
				_panel(awning,right*1.97,-front*.61,paint)
				_panel(awning-Vector3.UP*.13+front*.61,right*1.97,Vector3.UP*.14,TRIMS[style%8])
				_panel(awning-Vector3.UP*.26,right*1.97,front*.61,paint.darkened(.21))
			elif tile<12:
				_panel(p+Vector3.UP*(h*.73)''')
s=s.replace('''func build(''','''func _fire_escape(x:float,z:float,ground:float,h:float):
	var count:=maxi(roundi((h-.23)/3.4),1)
	var rise:=(h-.23)/count
	var metal:=Color("35404a")
	for j in count:
		var landing:=Vector3(x,ground+.23+j*rise+.48,z+.51)
		var rail:=landing+Vector3(0,.89,.52)
		_panel(landing,Vector3.RIGHT*2.3,Vector3.FORWARD*.51,metal)
		_panel(landing,Vector3.RIGHT*2.3,Vector3.BACK*.51,metal)
		_panel(landing+Vector3.BACK*.52,Vector3.RIGHT*2.3,Vector3.UP*.1,metal)
		_panel(rail,Vector3.RIGHT*2.3,Vector3.UP*.067,metal)
		for k in 6:
			_panel(rail+Vector3(k*.91-2.275,-.45,0),Vector3.RIGHT*.037,Vector3.UP*.44,metal)
		if j<count-1:
			var incline:=Vector3(1.62 if j%2==0 else -1.62,rise*.5,0)
			var center:=landing+Vector3(0,rise*.5,.54)
			var normal:=Vector3(incline.y,-incline.x,0).normalized()*.11
			_panel(center,normal,incline,metal)
			_panel(center+Vector3.UP*.81,normal*.4,incline,metal)

func build(''')
s=s.replace('''	elif district==2:
		if style%3!=0:''','''	elif district==2:
		if style%3==1:
			_fire_escape(-side*w*.22,d*.5,g,h)
		if style%3!=0:''')
s=s.replace('''			_rect(ox+6,y+68,23,21,logo)
			_rect(ox+8,y+70,19,14,trim)
			_rect(ox+10,y+73,15,3,logo)
			_rect(ox+13,y+79,9,2,logo)''','''			if (tile+col)%3==0:
				_rect(ox+6,y+68,23,21,logo)
				_rect(ox+8,y+70,19,14,trim)
				_rect(ox+10,y+73,15,3,logo)
				_rect(ox+13,y+79,9,2,logo)
			elif tile%2==1:
				for k in 3:
					_rect(ox+6,y+64+k*15,68,3,trim.lightened(.14))''')
s=s.replace('''		for j in 14:
			_rect(ox+50-j*3,y+42+j*5,6,5,Color("86a9b4").lerp(glass,.56))
			_rect(ox+61-j*3,y+42+j*5,3,5,Color("86a9b4").lerp(glass,.54))''','''		if (tile+col)%4==0:
			for j in 35:
				_rect(ox+50-j,y+42+j*2,6,2,Color("86a9b4").lerp(glass,.56))
				_rect(ox+61-j,y+42+j*2,3,2,Color("86a9b4").lerp(glass,.54))''')
s=s.replace('''	if n==count>>1''','''	if n==(count>>1)''')
open(p,'w').write(s)
