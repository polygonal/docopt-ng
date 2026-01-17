package docopt;

abstract class Pattern {

	public final type:Class<Pattern>;
	public var value:Dynamic;
	public var children:Array<Pattern>;

	public function new(name:String = null, value:Dynamic = null) {
		_name = name;
		this.value = value;
		type = Type.getClass( this );
		children = null;
	}

	var _name:String;

	public var name( get, never ):String;

	function get_name():String {
		return _name;
	}

	public function toString():String {
		var className = Type.getClassName( type );
		className = className.substr( className.lastIndexOf( '.' ) + 1 );
		return '$className(${name ?? "None"}, ${value})';
	}

	public function equals(other:Pattern):Bool {
		return toString() == other.toString();
	}

	public function hash():String {
		return toString();
	}

	public function match(left:Array<Pattern>, ?collected:Array<Pattern>):Match {
		throw 'Not implemented';
	}

	abstract function flat(...types:Pattern):Array<Pattern>;
}
