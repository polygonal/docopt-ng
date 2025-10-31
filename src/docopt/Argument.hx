package docopt;

class Argument extends LeafPattern {

	override function singleMatch(left:Array<LeafPattern>):SingleMatch {
		for( i in 0...left.length ) {
			var pattern = left[i];
			if( Std.isOfType( pattern, Argument ) ) {
				return { index : i, value : new Argument( name, pattern.value ) };
			}
		}
		return { index : null, value : null };
	}

	override function flat(...types:Pattern):Array<Pattern> {
		return super.flat(...types );
	}
}
