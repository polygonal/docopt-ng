package docopt;

class LeafPattern extends Pattern {

	public function singleMatch(left:Array<LeafPattern>):SingleMatch {
		throw new haxe.exceptions.NotImplementedException();
	}

	public function flat(...types:Pattern):Array<Pattern> {
		if( types.length == 0 ) return [this];
		for( i in types ) {
			if( i.type == type ) {
				return [this];
			}
		}
		return [];
	}

	override public function match(left:Array<Pattern>, ?collected:Array<Pattern>):Match {
		collected = collected ?? [];

		var tuple = singleMatch( cast left );
		var pos = tuple.index;
		var match = tuple.value;

		if( match == null || pos == null ) {
			return [false, left, collected];
		}
		var left_ = left.slice( 0, pos ).concat( left.slice( pos + 1 ) );
		var sameName = collected.filter( a -> a.name == this.name );

		var isInt = (v:Dynamic) -> Std.isOfType( v, Int );
		var isString = (v:Dynamic) -> Std.isOfType( v, String );
		var isArray = (v:Dynamic) -> v is Array;

		if( isInt( this.value ) && sameName.length > 0 ) {
			if( isInt( sameName[0].value ) ) {
				sameName[0].value += 1;
			}
			return [true, left_, collected];
		}
		if( isInt( this.value ) && sameName.length == 0 ) {
			match.value = 1;
			return [true, left_, collected.concat( [match] )];
		}

		if( sameName.length > 0 && isArray( this.value ) ) {
			var increment:Array<Dynamic> = null;
			if( isString( match.value ) ) {
				increment = [match.value];
			}

			if( sameName[0].value != null && increment != null ) {

				if( isArray( sameName[0].value ) ) {
					sameName[0].value = (cast sameName[0].value : Array<Dynamic>).concat( increment );
				}
			}
			return [true, left_, collected];
		} else if( sameName.length == 0 && isArray( this.value ) ) {
			if( isString( match.value ) ) {
				match.value = [match.value];
			}
			return [true, left_, collected.concat( [match] )];
		}
		return [true, left_, collected.concat( [match] )];
	}
}
