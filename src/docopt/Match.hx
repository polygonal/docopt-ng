package docopt;

abstract Match(Array<Dynamic>) from Array<Dynamic> {

	public inline function new(tuple:Array<Dynamic>) {
		this = tuple;
	}

	public var matched( get, never ):Bool;

	inline function get_matched():Bool {
		return this[0];
	}

	public var left( get, never ):Array<Pattern>;

	inline function get_left():Array<Pattern> {
		return this[1];
	}

	public var collected( get, never ):Array<Pattern>;

	inline function get_collected():Array<Pattern> {
		return this[2];
	}
}
