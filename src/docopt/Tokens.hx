package docopt;

class Tokens {

	public static function fromPattern(source:String):Tokens {
		source = ~/([\[\]\(\)\|]|\.\.\.)/g.replace( source, ' $1 ' );
		var fragments = ~/\s+/g.split( source ).filter( e -> !e.isWhite() );
		return new Tokens( fragments, DocoptLanguageError );
	}

	public var errorClass:Class<Dynamic>;

	var arr:Array<String>;

	public function new(v:Dynamic, ?errorClass:Class<Dynamic>) {
		if( v is Array ) {
			arr = v;
		} else {
			arr = (cast v : String).pysplit();
		}
		this.errorClass = errorClass ?? DocoptExit;
	}

	public function error(message:String):Dynamic {
		return Type.createInstance( errorClass, [message] );
	}

	public function iterator():Iterator<String> {
		return arr.iterator();
	}

	public function move():String {
		return arr.length > 0 ? arr.shift() : null;
	}

	public function current():String {
		return arr.length > 0 ? arr[0] : null;
	}

	public function join(sep:String):String {
		return arr.join( sep );
	}
}
