package docopt;

class Option extends LeafPattern {

	public var short:String;
	public var longer:String;
	public var argcount:Int;

	public function new(short:String = null, longer:String = null, argcount = 0, value:Dynamic = null) {
		super();
		this.short = short;
		this.longer = longer;
		this.argcount = argcount;
		if( value == null ) {
			value = false;
		}
		this.value = ((value == null || value == false) && argcount > 0) ? null : value;
	}

	public static function parse(optionDescription:String):Option {
		assert( optionDescription.indexOf( '\n' ) == -1 );
		optionDescription = StringTools.trim( optionDescription );
		var split = ~/\s{2,}|$/.split( optionDescription );

		var options = split[0];
		options = StringTools.replace( options, ',', ' ' );
		options = StringTools.replace( options, '=', ' ' );

		var description = split[1];

		var short = null, longer = null, argcount = 0, value = null;
		var opts = ~/\s+/g.split( options );
		for( o in opts ) {
			if( o.startsWith( '--' ) ) {
				longer = o;
			} else if( o.startsWith( '-' ) ) {
				short = o;
			} else {
				argcount = 1;
			}
		}

		if( argcount > 0 ) {
			var r = ~/\[default:\s*(.*?)\]/i;
			var match = r.match( description );
			value = match ? r.matched( 1 ) : null;
		}

		return new Option( short, longer, argcount, value );
	}

	override public function singleMatch(left:Array<LeafPattern>):SingleMatch {
		for( i in 0...left.length ) {
			if( name == left[i].name )
				return { index : i, value : left[i] };
		}
		return { index : null, value : null };
	}

	override function get_name():String {
		return longer ?? short;
	}

	override function toString():String {
		return 'Option(${short ?? 'None'}, ${longer ?? 'None'}, ${argcount}, ${value ?? 'None'})';
	}
}
