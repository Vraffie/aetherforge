extends SceneTree
# The shared resource ledger on its own: stand-in lanes, no game. Payment is all or
# nothing, repeated and aliased ids add up, a failed transaction is rolled back, and a
# refund reads only its receipt. Game behaviour is in resource_recipes.
const Ledger=preload("res://contracts/resource_ledger.gd")
const Lane=preload("res://contracts/resource_lane.gd")
const MAX: int=9223372036854775807
const KEPT: Array[String]=["wallet","cogs","crop","item"]
var failures: Array[String]=[]
var stock: Dictionary={}
var limit: Dictionary={}
var refuse_take: Array[String]=[]
var refuse_give: Array[String]=[]
var log: Array=[]

func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
func _key(name: String, key: String) -> String:
	return name+"/"+key
func _held(name: String, key: String) -> int:
	return stock.get(_key(name,key),0)
func _room(name: String, key: String) -> int:
	return limit.get(_key(name,key),MAX-_held(name,key))
func _take(name: String, key: String, amount: int) -> bool:
	if refuse_take.has(name) or _held(name,key)<amount: return false
	stock[_key(name,key)]=_held(name,key)-amount
	log.append(["take",name,key,amount])
	return true
func _give(name: String, key: String, amount: int) -> bool:
	if refuse_give.has(name) or amount>_room(name,key): return false
	stock[_key(name,key)]=_held(name,key)+amount
	log.append(["give",name,key,amount])
	return true
func lane(name: String) -> Lane:
	return Lane.new(
		func(key: String) -> int: return _held(name,key),
		func(key: String) -> int: return _room(name,key),
		func(key: String, amount: int) -> bool: return _take(name,key,amount),
		func(key: String, amount: int) -> bool: return _give(name,key,amount),
		KEPT.has(name))
func ledger(names: Array=["ore","bar","wallet","cogs","crop","item"]) -> Ledger:
	var lanes: Dictionary={}
	for name in names: lanes[name]=lane(name)
	return Ledger.new(lanes)
func reset(values: Dictionary={}) -> void:
	stock=values.duplicate()
	limit={}
	refuse_take=[]
	refuse_give=[]
	log=[]
func rows(pairs: Array) -> Array:
	var out: Array=[]
	for pair in pairs: out.append({"id": pair[0], "amount": pair[1]})
	return out
func receipt_ids(receipt: Dictionary) -> Array:
	return receipt.lines.map(func(line): return line.id)
func full() -> Dictionary:
	return {"ore/3": 10, "bar/1": 5, "wallet/shards": 7, "cogs/": 9, "crop/embercap": 4, "item/ration": 2}
func mixed() -> Array:
	return rows([["ore",4],["bar1",2],["shards",3],["cogs",9],["crop:embercap",4],["item:ration",1]])

func _initialize() -> void:
	_ids()
	_payment()
	_providers()
	_duplicates()
	_amounts()
	_failures()
	_refunds()
	_receipts()
	_lanes()
	for message in failures: printerr(message)
	print(JSON.stringify({"suite":"resource_ledger","passed":failures.is_empty(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)

func _ids() -> void:
	check(Ledger.resolve("ore",3)=={"lane":"ore","key":"3","id":"ore:3"},"bare ore is the tier at pay time")
	check(Ledger.resolve("ore").is_empty() and Ledger.resolve("ore",-1).is_empty() and Ledger.resolve("ore",10000).is_empty(),"bare ore without a tier is not an input")
	check(Ledger.resolve("ore:07",0).id=="ore:7" and Ledger.resolve("ore:7",0).key=="7","a specific ore tier has one canonical id")
	check(Ledger.resolve("ore:").is_empty() and Ledger.resolve("ore:12345").is_empty() and Ledger.resolve("ore:-1").is_empty() and Ledger.resolve("ore:1x").is_empty(),"bad ore tiers are refused")
	check(Ledger.resolve("bar2")=={"lane":"bar","key":"2","id":"bar2"} and Ledger.resolve("bar002").id=="bar2","bars are Forge items by number")
	check(Ledger.resolve("bar1000").is_empty() or Ledger.resolve("bar1000").lane!="bar","a four digit bar number is not a bar")
	check(Ledger.resolve("cogs")=={"lane":"cogs","key":"","id":"cogs"},"cogs have their own lane")
	check(Ledger.resolve("crop:embercap").lane=="crop" and Ledger.resolve("item:ration").lane=="item","crops and items are their own lanes")
	check(Ledger.resolve("crop:Bad").is_empty() and Ledger.resolve("item:").is_empty() and Ledger.resolve("weird:x").is_empty() and Ledger.resolve("crop:a:b").is_empty(),"unknown prefixes and names are refused")
	check(Ledger.resolve("shards")=={"lane":"wallet","key":"shards","id":"shards"},"any other bare name is a venture wallet currency")
	check(Ledger.resolve("Shards").is_empty() and Ledger.resolve("a b").is_empty() and Ledger.resolve("").is_empty() and Ledger.resolve("x".repeat(41)).is_empty(),"wallet names are lower case words")
	check(Ledger.resolve(5).is_empty() and Ledger.resolve(null).is_empty() and Ledger.resolve(["cogs"]).is_empty(),"an id must be a string")

func _payment() -> void:
	reset(full())
	var bank:=ledger()
	check(bank.can_pay(mixed(),3),"a full stock can pay")
	check(log.is_empty(),"asking changes nothing")
	var paid:=bank.pay(mixed(),3,"gatebreaker",5)
	check(paid.state=="paid" and paid.ref=="gatebreaker" and paid.epoch==5,"the receipt keeps the queue identity and epoch")
	check(receipt_ids(paid)==["ore:3","bar1","shards","cogs","crop:embercap","item:ration"],"the receipt keeps resolved ids in order")
	check(paid.lines.map(func(line): return line.keep)==[false,false,true,true,true,true],"the receipt remembers which inputs a Reforge keeps")
	check(paid.lines.map(func(line): return line.amount)==[4,2,3,9,4,1],"the receipt keeps the amounts paid")
	check(stock=={"ore/3":6,"bar/1":3,"wallet/shards":4,"cogs/":0,"crop/embercap":0,"item/ration":1},"every input was taken once")
	reset(full())
	var legacy:=bank.pay({"ore":4,"bar1":2,"shards":3},3,"",0)
	reset(full())
	var listed:=bank.pay(rows([["ore",4],["bar1",2],["shards",3]]),3,"",0)
	check(legacy==listed and not legacy.is_empty(),"a dictionary and a list pay the same way")
	reset(full())
	check(bank.pay([],3,"nothing",1).lines==[] and stock==full(),"an empty list costs nothing")
	check(bank.pay(rows([["cogs",10]]),3).is_empty() and stock==full() and bank.last_error=="short" and bank.last_id=="cogs","a short stock refuses with the reason and takes nothing")
	check(not bank.can_pay(rows([["ore",4],["cogs",10]]),3) and bank.last_error=="short","one short input makes the whole list unpayable")
	check(bank.pay(rows([["ore",4],["cogs",10]]),3).is_empty() and stock==full() and log.is_empty(),"nothing is taken when a later input is short")

func _providers() -> void:
	reset(full())
	var ore_only:=ledger(["ore"])
	check(ore_only.pay(rows([["cogs",1]]),3).is_empty() and ore_only.last_error=="provider" and ore_only.last_id=="cogs","a missing provider refuses payment")
	check(not ore_only.can_pay(rows([["crop:embercap",1]]),3) and ore_only.last_error=="provider","a missing provider cannot pay")
	check(ore_only.pay(rows([["ore",2],["item:ration",1]]),3).is_empty() and stock==full() and log.is_empty(),"nothing is taken before a missing provider is noticed")
	check(ore_only.pay(rows([["cogs",0]]),3).is_empty() and ore_only.last_error=="provider","a zero amount still needs its provider")
	check(Ledger.new().pay(rows([["ore",1]]),3).is_empty() and Ledger.new().pay([],3).lines==[],"a ledger with no lanes pays only nothing")
	check(Ledger.new({"ore":5,"bar":"x","cogs":null}).has_lane("ore")==false,"only lanes are lanes")
	var bare:=ledger()
	check(bare.pay(rows([["ore",1]])).is_empty() and bare.last_error=="id" and bare.last_id=="ore","bare ore without a tier is not payable and the id is named")
	check(bare.pay(rows([["weird:x",1]]),3).is_empty() and bare.last_error=="id" and stock==full(),"an unknown id refuses before any change")
	# A refund needs only the providers of the inputs that come back.
	reset(full())
	var paid:=ledger().pay(mixed(),3,"x",2)
	var before:=stock.duplicate()
	var receipt_before:=paid.duplicate(true)
	var no_cogs:=ledger(["ore","bar","wallet","crop","item"])
	check(no_cogs.refund(paid,2).is_empty() and no_cogs.last_error=="provider" and no_cogs.last_id=="cogs","a refund with a missing provider changes nothing")
	check(stock==before and paid==receipt_before and paid.state=="paid","and the receipt is kept as it was")
	check(not no_cogs.can_refund(paid,2),"and it says so beforehand")
	var later:=no_cogs.refund(paid,3)
	check(later.is_empty() and no_cogs.last_id=="cogs","a kept input still needs its provider after a Reforge")
	var no_stock:=ledger(["wallet","cogs","crop","item"])
	check(not no_stock.refund(paid,3).is_empty() and stock["cogs/"]==9 and stock["wallet/shards"]==7,"inputs a Reforge reset need no provider to be skipped")

func _duplicates() -> void:
	reset(full())
	var bank:=ledger()
	var both:=bank.pay(rows([["ore:3",2],["ore",3]]),3,"",0)
	check(both.lines.size()==1 and both.lines[0].id=="ore:3" and both.lines[0].amount==5 and stock["ore/3"]==5,"a tier and its bare alias are paid as one input")
	reset(full())
	var order:=bank.pay(rows([["cogs",1],["shards",1],["cogs",1]]),3,"",0)
	check(receipt_ids(order)==["cogs","shards"] and order.lines[0].amount==2,"repeated ids add up in order of first appearance")
	reset(full())
	check(bank.pay({"ore":2,"ore:3":3},3,"",0).lines[0].amount==5,"a dictionary can alias too")
	reset(full())
	stock["ore/3"]=4
	check(not bank.can_pay(rows([["ore",3],["ore:3",3]]),3) and bank.last_error=="short" and bank.last_id=="ore:3","repeating an input cannot slip past the stock check")
	check(bank.pay(rows([["ore",3],["ore:3",3]]),3).is_empty() and stock["ore/3"]==4 and log.is_empty(),"and nothing is taken")
	reset(full())
	var zero:=bank.pay(rows([["cogs",0],["cogs",3],["shards",0]]),3,"",0)
	check(receipt_ids(zero)==["cogs"] and zero.lines[0].amount==3,"zero amounts add nothing and make no line")
	var lines:Array=[]
	var fat:Dictionary={}
	for number in range(17):
		lines.append(["bar%d"%number,1])
		fat["bar/%d"%number]=1
	reset(fat)
	check(bank.pay(rows(lines),0).is_empty() and bank.last_error=="lines" and log.is_empty(),"seventeen distinct inputs are too many")
	lines.pop_back()
	check(bank.pay(rows(lines),0).lines.size()==16,"sixteen distinct inputs are the most")
	reset({"bar/3": 100})
	var same:Array=[]
	for number in range(40): same.append(["bar3",1])
	check(bank.pay(rows(same),0).get("lines")==[{"id":"bar3","amount":40,"keep":false}] and stock["bar/3"]==60,"many copies of one input are one line")
	check(bank.pay(5,0).is_empty() and bank.last_error=="shape" and bank.pay(null,0).is_empty() and bank.pay("cogs",0).is_empty(),"a cost must be a list or a dictionary")
	check(bank.pay([5],0).is_empty() and bank.last_error=="shape" and bank.pay([{"id":"cogs"}],0).is_empty() and bank.pay([{"id":"cogs","amount":1,"extra":2}],0).is_empty(),"a row has exactly an id and an amount")

func _amounts() -> void:
	var bank:=ledger()
	reset({"cogs/": 10})
	for bad in [1.0,-1,"5",true,null,[1]]:
		check(bank.pay([{"id":"cogs","amount":bad}],0).is_empty() and bank.last_error=="amount" and stock=={"cogs/":10},"amount %s is refused"%str(bad))
	reset({"cogs/": MAX})
	var big:=bank.pay(rows([["cogs",MAX]]),0,"",0)
	check(big.lines[0].amount==MAX and stock["cogs/"]==0,"the largest whole amount can be paid")
	check(Ledger.encode(big).lines[0].amount=="9223372036854775807","a saved amount is text, never rounded as a float")
	check(Ledger.decode(JSON.parse_string(JSON.stringify(Ledger.encode(big))),"x").lines[0].amount==MAX,"and it reads back exactly")
	check(bank.refund(big,0).state=="refunded" and stock["cogs/"]==MAX,"and comes back in full")
	reset({"cogs/": MAX})
	check(bank.pay(rows([["cogs",MAX],["cogs",1]]),0).is_empty() and bank.last_error=="overflow" and stock["cogs/"]==MAX,"amounts that add past the largest whole number are refused")
	check(bank.pay(rows([["cogs",MAX/2+1],["cogs",MAX/2+1]]),0).is_empty() and bank.last_error=="overflow","two halves that wrap are refused")
	check(bank.pay({"cogs":MAX},0).lines[0].amount==MAX,"a dictionary takes the largest amount too")
	reset({"cogs/": 5})
	check(bank.pay(rows([["cogs",MAX]]),0).is_empty() and bank.last_error=="short" and stock["cogs/"]==5,"a huge cost is just short")
	reset({"ore/3": 1000000000000000000, "wallet/shards": MAX})
	check(bank.pay(rows([["ore",999999999999999999],["shards",MAX-1]]),3).lines.size()==2 and stock["ore/3"]==1 and stock["wallet/shards"]==1,"large amounts in several lanes pay exactly")
	for text in ["9223372036854775808","99999999999999999999","-5","05","0","1.5",""," 5","+5","5 ","1e3","٣"]:
		var saved:={"epoch":1,"lines":[{"id":"cogs","amount":text,"keep":true}]}
		check(Ledger.decode(saved,"x").is_empty(),"a saved amount of '%s' is not a receipt"%text)
	check(Ledger.decode({"epoch":1,"lines":[{"id":"cogs","amount":5,"keep":true}]},"x").is_empty(),"a saved amount that is a number is not a receipt")
	reset({"cogs/": 10})
	check(bank.pay(rows([["cogs",1]]),0,"",-1).is_empty() and bank.last_error=="epoch" and bank.pay(rows([["cogs",1]]),0,"",Ledger.MAX_EPOCH+1).is_empty(),"an epoch out of range is refused")
	check(bank.pay(rows([["cogs",1]]),0,"",Ledger.MAX_EPOCH).epoch==Ledger.MAX_EPOCH,"the largest epoch is accepted")
	check(bank.pay(rows([["ore",1]]),10000).is_empty() and bank.last_error=="id" and stock=={"cogs/":9},"a tier that is not one is refused")
	var small:=ledger()
	reset({"cogs/": 5})
	var weird:=Ledger.new({"cogs":Lane.new(func(_key): return -5,func(_key): return -5,func(_key,_amount): return true,func(_key,_amount): return true,true)})
	check(weird.pay(rows([["cogs",1]]),0).is_empty() and weird.last_error=="short","a provider that reports less than nothing holds nothing")
	check(small.can_pay(rows([["cogs",5]]),0),"a normal stock still pays")

func _failures() -> void:
	var bank:=ledger()
	reset({"ore/3": 5,"wallet/shards": 5,"cogs/": 5})
	refuse_take=["wallet"]
	var spec:=rows([["ore",2],["shards",1],["cogs",1]])
	check(bank.pay(spec,3,"x",1).is_empty() and bank.last_error=="take" and bank.last_id=="shards","a take that fails is reported")
	check(stock=={"ore/3":5,"wallet/shards":5,"cogs/":5},"and everything already taken is given back")
	check(log==[["take","ore","3",2],["give","ore","3",2]],"in order: take, then give back, and cogs were never touched")
	refuse_take=[]
	log=[]
	var again:=bank.pay(spec,3,"x",1)
	check(not again.is_empty() and stock=={"ore/3":3,"wallet/shards":4,"cogs/":4},"the same payment works once the stock allows and takes each input once")
	reset({"ore/3": 5,"wallet/shards": 5,"cogs/": 5})
	refuse_take=["wallet"]
	refuse_give=["ore"]
	check(bank.pay(spec,3,"x",1).is_empty() and bank.last_error=="rollback" and bank.last_id=="shards","a rollback that also fails is reported as one")
	reset({"ore/3": 5,"wallet/shards": 5,"cogs/": 5})
	var liar:=Ledger.new({"ore":Lane.new(func(_key): return 99,func(_key): return 99,func(_key,_amount): return 1,func(_key,_amount): return true,false)})
	check(liar.pay(rows([["ore",1]]),3).is_empty() and liar.last_error=="take","a take that answers anything but true failed")
	var silent:=Ledger.new({"ore":Lane.new(func(_key): return 99,func(_key): return 99,func(_key,_amount): pass,func(_key,_amount): return true,false)})
	check(silent.pay(rows([["ore",1]]),3).is_empty(),"a take that answers nothing failed")
	var late:=Ledger.new({"ore":lane("ore"),"cogs":Lane.new(func(_key): return 9,func(_key): return 9,func(_key,_amount): return false,func(_key,_amount): return true,true)})
	reset({"ore/3": 5})
	check(late.pay(rows([["ore",2],["cogs",1]]),3).is_empty() and stock=={"ore/3":5} and late.last_error=="take","a provider that reports stock it cannot take fails the payment and restores the rest")
	check(late.pay(rows([["ore",2],["cogs",1]]),3).is_empty() and stock=={"ore/3":5},"and it fails the same way each time")

func _refunds() -> void:
	var bank:=ledger()
	reset(full())
	var paid:=bank.pay(mixed(),3,"gatebreaker",5)
	var spent:=stock.duplicate()
	check(bank.can_refund(paid,5),"a paid receipt can be refunded")
	var settled:=bank.refund(paid,5)
	check(settled.state=="refunded" and settled.ref=="gatebreaker" and settled.lines==paid.lines,"a refund returns the settled receipt")
	check(stock==full(),"every input comes back to where it was taken")
	check(paid.state=="paid","and the receipt that was read is not changed")
	var after:=stock.duplicate()
	check(bank.refund(settled,5).is_empty() and bank.last_error=="settled" and stock==after,"a settled receipt refunds nothing, however often it is tried")
	check(not bank.can_refund(settled,5),"and cannot be refunded")
	# A Reforge between payment and refund.
	reset(full())
	var old:=bank.pay(mixed(),3,"gatebreaker",5)
	var reset_state:=stock.duplicate()
	var kept:=bank.refund(old,6)
	check(kept.state=="refunded",
		"a refund after a Reforge still settles the receipt")
	check(stock["ore/3"]==reset_state["ore/3"] and stock["bar/1"]==reset_state["bar/1"],"ore and bars a Reforge reset never come back")
	check(stock["wallet/shards"]==7 and stock["cogs/"]==9 and stock["crop/embercap"]==4 and stock["item/ration"]==2,"wallet, cogs, crops and items are kept and come back")
	check(bank.refund(kept,6).is_empty() and stock["cogs/"]==9,"and only once")
	# The refund follows the receipt, not the current depth.
	reset(full())
	var deep:=bank.pay(rows([["ore",4]]),3,"",1)
	check(bank.refund(deep,1).state=="refunded" and stock["ore/3"]==10 and not stock.has("ore/7"),"ore goes back to the tier it was taken from")
	# Room.
	reset(full())
	var housed:=bank.pay(mixed(),3,"x",5)
	limit["wallet/shards"]=2
	var held:=stock.duplicate()
	check(bank.refund(housed,5).is_empty() and bank.last_error=="room" and bank.last_id=="shards","a refund that does not fit is refused")
	check(stock==held and not log.any(func(row): return row[0]=="give"),"and nothing at all is given, not even the inputs with room")
	check(housed.state=="paid" and not bank.can_refund(housed,5),"and the receipt stays paid")
	limit.erase("wallet/shards")
	check(bank.refund(housed,5).state=="refunded" and stock==full(),"it can be refunded once there is room")
	reset(full())
	var tight:=bank.pay(mixed(),3,"x",5)
	limit["item/ration"]=0
	check(bank.refund(tight,5).is_empty() and bank.last_error=="room" and bank.last_id=="item:ration","the last input without room blocks the whole refund")
	check(bank.refund(tight,6).is_empty() and bank.last_id=="item:ration","and also after a Reforge")
	limit["item/ration"]=1
	check(bank.refund(tight,6).state=="refunded","exactly enough room is enough")
	# A give that fails part way.
	reset(full())
	var partial:=bank.pay(mixed(),3,"x",5)
	var empty:=stock.duplicate()
	refuse_give=["crop"]
	log=[]
	check(bank.refund(partial,5).is_empty() and bank.last_error=="give" and stock==empty,"a give that fails is taken back and the stock is as before")
	check(partial.state=="paid","and the receipt stays paid")
	refuse_give=["crop","bar"]
	refuse_take=["ore"]
	check(bank.refund(partial,5).is_empty() and bank.last_error=="rollback","a take-back that also fails is reported as one")
	reset(full())
	var once:=bank.pay(mixed(),3,"x",5)
	refuse_give=[]
	refuse_take=[]
	check(bank.refund(once,5).state=="refunded" and stock==full(),"and after the failure a refund can still succeed")
	check(not bank.can_refund({},5) and bank.last_error=="receipt" and not bank.can_refund(null,5) and not bank.can_refund(once,-1) and bank.last_error=="epoch","a refund needs a receipt and a real epoch")

func _receipts() -> void:
	var good:={"state":"paid","ref":"x","epoch":3,"lines":[{"id":"cogs","amount":2,"keep":true},{"id":"ore:3","amount":1,"keep":false}]}
	check(Ledger.valid(good),"a well formed receipt is valid")
	var cases:={
		"not a dictionary":5,
		"state":{"state":"open","ref":"x","epoch":3,"lines":[]},
		"no ref":{"state":"paid","epoch":3,"lines":[]},
		"ref type":{"state":"paid","ref":5,"epoch":3,"lines":[]},
		"epoch float":{"state":"paid","ref":"x","epoch":3.0,"lines":[]},
		"epoch negative":{"state":"paid","ref":"x","epoch":-1,"lines":[]},
		"epoch large":{"state":"paid","ref":"x","epoch":Ledger.MAX_EPOCH+1,"lines":[]},
		"lines type":{"state":"paid","ref":"x","epoch":3,"lines":{}},
		"no keep":{"state":"paid","ref":"x","epoch":3,"lines":[{"id":"cogs","amount":2}]},
		"keep type":{"state":"paid","ref":"x","epoch":3,"lines":[{"id":"cogs","amount":2,"keep":1}]},
		"zero amount":{"state":"paid","ref":"x","epoch":3,"lines":[{"id":"cogs","amount":0,"keep":true}]},
		"float amount":{"state":"paid","ref":"x","epoch":3,"lines":[{"id":"cogs","amount":2.0,"keep":true}]},
		"bare ore":{"state":"paid","ref":"x","epoch":3,"lines":[{"id":"ore","amount":2,"keep":false}]},
		"odd id":{"state":"paid","ref":"x","epoch":3,"lines":[{"id":"ore:07","amount":2,"keep":false}]},
		"duplicate":{"state":"paid","ref":"x","epoch":3,"lines":[{"id":"cogs","amount":2,"keep":true},{"id":"cogs","amount":1,"keep":true}]},
		"bad id":{"state":"paid","ref":"x","epoch":3,"lines":[{"id":"Who","amount":2,"keep":true}]},
	}
	for name in cases: check(not Ledger.valid(cases[name]),"an invalid receipt is refused: "+name)
	var seventeen:Array=[]
	for number in range(17): seventeen.append({"id":"bar%d"%number,"amount":1,"keep":false})
	check(not Ledger.valid({"state":"paid","ref":"x","epoch":3,"lines":seventeen}),"a receipt with seventeen lines is refused")
	var saved:=Ledger.encode(good)
	check(saved=={"epoch":3,"lines":[{"id":"cogs","amount":"2","keep":true},{"id":"ore:3","amount":"1","keep":false}]},"a saved receipt is its epoch and its lines")
	check(Ledger.decode(saved,"x")==good,"a saved receipt reads back")
	check(Ledger.decode(JSON.parse_string(JSON.stringify(saved)),"x")==good,"also after JSON, where numbers become floats")
	check(Ledger.decode(saved,"other").ref=="other","the queue identity comes from the queue")
	check(Ledger.decode(5,"x").is_empty() and Ledger.decode(null,"x").is_empty() and Ledger.decode({},"x").is_empty(),"a missing receipt is empty")
	for name in ["epoch","lines"]:
		var damaged:=saved.duplicate(true)
		damaged.erase(name)
		check(Ledger.decode(damaged,"x").is_empty(),"a saved receipt without "+name+" is empty")
	for epoch in [-1,1.5,"3",null,Ledger.MAX_EPOCH+1]:
		var damaged:=saved.duplicate(true)
		damaged.epoch=epoch
		check(Ledger.decode(damaged,"x").is_empty(),"a saved receipt with epoch %s is empty"%str(epoch))
	var twice:=saved.duplicate(true)
	twice.lines.append(twice.lines[0].duplicate())
	check(Ledger.decode(twice,"x").is_empty(),"a saved receipt that repeats an id is empty")
	var keep_text:=saved.duplicate(true)
	keep_text.lines[0].keep="true"
	check(Ledger.decode(keep_text,"x").is_empty(),"a saved keep flag must be a boolean")
	var numeric:=saved.duplicate(true)
	numeric.lines[0].id=5
	check(Ledger.decode(numeric,"x").is_empty(),"a saved id must be text")
	var extra:=saved.duplicate(true)
	extra.state="refunded"
	extra.extra=5
	check(Ledger.decode(extra,"x").state=="paid","a saved receipt is always read as paid, and unknown keys are ignored")
	check(Ledger.decode({"epoch":3,"lines":seventeen.map(func(line): return {"id":line.id,"amount":"1","keep":false})},"x").is_empty(),"a saved receipt with seventeen lines is empty")
	reset(full())
	var bank:=ledger()
	var paid:=bank.pay(mixed(),3,"x",5)
	var read:=Ledger.decode(JSON.parse_string(JSON.stringify(Ledger.encode(paid))),"x")
	check(read==paid and bank.refund(read,5).state=="refunded" and stock==full(),"a receipt that went through a save refunds like the original")

func _lanes() -> void:
	var original:=ledger(["ore"])
	var copy=original.with_lane("cogs",lane("cogs"))
	check(not original.has_lane("cogs") and copy.has_lane("cogs") and copy.has_lane("ore"),"with_lane gives a copy and leaves the original alone")
	reset({"cogs/": 3})
	var replaced=copy.with_lane("cogs",null)
	check(replaced.has_lane("cogs") and copy.pay(rows([["cogs",1]]),0).lines.size()==1,"a null lane changes nothing")
	var empty:=Lane.new()
	check(empty.held("x")==0 and empty.room("x")==0 and not empty.take("x",1) and not empty.give("x",1) and not empty.keeps,"a lane without callbacks holds nothing and refuses")
	reset({"cogs/": 3})
	var plain:=lane("cogs")
	check(not plain.take("",-1) and not plain.give("",-1) and plain.held("")==3,"a negative amount is never taken or given")
	check(Ledger.new({"cogs":empty}).pay(rows([["cogs",1]]),0).is_empty(),"a lane without callbacks cannot pay")
	check(Ledger.new({"cogs":empty}).can_pay(rows([["cogs",0]]),0),"and costs nothing for nothing")
