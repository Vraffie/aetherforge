extends RefCounted
## Composition for extracted owners. The legacy Session still composes owners
## not yet migrated; only this file constructs extracted components.
const Finds = preload("res://components/finds/component.gd")
const CurrencyPort = preload("res://contracts/currency_port.gd")
const Wallet = preload("res://components/wallet/component.gd")
const LegacyVentures = preload("res://domains/ventures/ventures.gd")
const Veins = preload("res://components/veins/component.gd")
const StockPayment = preload("res://contracts/stock_payment.gd")
const Kegs = preload("res://components/kegs/component.gd")
const KegEffects = preload("res://contracts/keg_effects.gd")
const Lodes = preload("res://components/lodes/component.gd")
const Geodes = preload("res://components/geodes/component.gd")
const Chests = preload("res://components/chests/component.gd")
const Statistics = preload("res://components/statistics/component.gd")
const StatisticsFrame = preload("res://contracts/statistics_frame.gd")
static func create_statistics():
	return Statistics.new()
static func statistics_frame(ticks: int, away: int, rocks: int) -> Dictionary:
	return StatisticsFrame.make(ticks, away, rocks)

static func create_chests():
	return Chests.new()

static func create_geodes():
	return Geodes.new()

static func create_lodes():
	return Lodes.new()

static func create_kegs():
	return Kegs.new()
static func keg_effects(lodes = null) -> Dictionary:
	if lodes==null: return KegEffects.make()
	return KegEffects.make(lodes.bonus("satchel"),lodes.bonus("fuse"),lodes.bonus("powder"),lodes.bonus("spare"))

static func create_veins():
	return Veins.new()
static func stock_payment(provider = null):
	if provider==null: return StockPayment.new()
	return StockPayment.new(provider.can_take_stock,provider.take_stock)

static func create_wallet():
	return Wallet.new()
static func create_ventures():
	var wallet=create_wallet()
	var currency=CurrencyPort.new(wallet.held,wallet.give,wallet.take)
	var ventures=LegacyVentures.new(wallet,currency)
	bind_finds(ventures,create_finds(currency))
	return ventures
static func create_finds(currency = null):
	return Finds.new(currency)
static func bind_finds(ventures, finds) -> void:
	ventures.attach_finds(finds)
	finds.effects_changed.connect(ventures.finds_changed)
static func bind_venture_effects(ventures, callback: Callable) -> void:
	ventures.effects_changed.connect(callback)
