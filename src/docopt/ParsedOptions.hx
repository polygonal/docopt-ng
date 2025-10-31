package docopt;

abstract ParsedOptions(Dynamic) {

	public function new() {
		this = {};
	}

	@:op(a.b)
	public function get(key:String):ParsedOption {
		if( Reflect.hasField( this, key ) ) {
			return Reflect.field( this, key );
		}
		var fields = Reflect.fields( this );
		for( f in fields ) {
			var alt = StringTools.replace( f.lstrip( '-' ), '-', '_' );
			if( key == alt ) {
				return Reflect.field( this, f );
			}
			alt = f.lstrip( '<' ).rstrip( '>' );
			if( key == alt ) {
				return Reflect.field( this, f );
			}
		}
		return null;
	}

	public function toString():String {
		#if utest
		// Match python reference implementation.
		var fields = Reflect.fields( this );
		if( fields.length == 0 ) return '{}';
		fields.sort((a, b) -> a.toLowerCase() <= b.toLowerCase() ? -1 : 1 );
		var a = [];
		for( f in fields ) {
			a.push( '$f: ${Reflect.field( this, f )}' );
		}
		return '{' + a.join( ',\n ' ) + '}';
		#else
		var fields = Reflect.fields( this );
		if( fields.length == 0 ) return '{}';
		fields.sort((a, b) -> a.toLowerCase() <= b.toLowerCase() ? -1 : 1 );
		var maxLen = 0;
		for( f in fields ) {
			maxLen = Std.int( Math.max( f.length, maxLen ) );
		}
		var a = [];
		for( f in fields ) {
			var key = StringTools.lpad( f, ' ', maxLen );
			var val = Reflect.field( this, f );
			a.push( '$key:$val' );
		}
		return '{\n' + a.join( ',\n ' ) + '}';
		#end
	}
}

@:forward
abstract ParsedOption(Dynamic) to Dynamic {

	public inline function new(value:Dynamic) {
		this = value;
	}

	public inline function asString():Null<String> {
		return this is String ? this : null;
	}

	public inline function asBool():Null<Bool> {
		return this == null ? null : this == true;
	}

	public inline function asInt(?defaultValue:Null<Int>):Null<Int> {
		var v = Std.parseInt( this );
		if( defaultValue != null ) {
			return v ?? defaultValue;
		}
		assert( v != null );
		return v;
	}

	public inline function asFloat(?defaultValue:Null<Float>):Null<Float> {
		var v = Std.parseFloat( this );
		if( defaultValue != null ) {
			return Math.isNaN( v ) ? defaultValue : v;
		}
		assert( !Math.isNaN( v ) );
		return v;
	}
}
