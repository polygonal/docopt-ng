package docopt;

class Command extends Argument {

	public function new(name:String, value:Dynamic = false) {
		super( name, value );
	}

	override function singleMatch(left:Array<LeafPattern>):SingleMatch {
		for( i in 0...left.length ) {
			var pattern = left[i];
			if( Std.isOfType( pattern, Argument ) ) {
				if( pattern.value == name ) {
					return { index : i, value : new Command( name, true ) };
				} else {
					break;
				}
			}
		}
		return { index : null, value : null };
	}

	override function flat(...types:Pattern):Array<Pattern> {
		return super.flat(...types );
	}
}
