package docopt;

class BranchPattern extends Pattern {

	public function new(...children:Pattern) {
		super();
		this.children = children.toArray();
	}

	public function fix():BranchPattern {
		fixIdentities();
		fixRepeatingArguments();
		return this;
	}

	public function fixIdentities(?uniq:Array<Pattern>) {
		var flattened = flat();
		if( uniq == null ) {
			uniq = new HashSet(...flattened ).toArray();
		}
		for( i in 0...children.length ) {
			var child = children[i];
			if( child.children == null ) {
				assert( Lambda.exists( uniq, e -> e.equals( child ) ) );
				var c = Lambda.find( uniq, e -> e.equals( child ) );
				children[i] = c;
			} else {
				(cast child : BranchPattern).fixIdentities( uniq );
			}
		}
	}

	public function fixRepeatingArguments():BranchPattern {
		var either:Array<Array<Pattern>> = [];
		for( child in transform( this ).children ) {
			either.push( child.children.copy() );
		}

		for( case1 in either ) {
			var filtered:Array<Pattern> = [];
			for( child in case1 ) {
				var c = 0;
				for( i in case1 ) {
					if( i.equals( child ) ) {
						c++;
					}
				}
				if( c > 1 ) {
					filtered.push( child );
				}
			}

			for( e in filtered ) {
				if( e.type == Argument || (e.type == Option && (cast e : Option).argcount > 0) ) {
					if( e.value == null ) {
						e.value = [];
					} else if( !(e.value is Array) ) {
						e.value = (cast e.value : String).pysplit();
					}
				}
				if( e.type == Command || (e.type == Option && (cast e : Option).argcount == 0) ) {
					e.value = 0;
				}
			}
		}
		return this;
	}

	override public function toString():String {
		return '${Type.getClassName( type )}(${children.map( c -> c.toString() ).join( ', ' )})';
	}

	public function flat(...types:Pattern):Array<Pattern> {
		for( i in types ) {
			if( i.type == type ) {
				return [(cast this : Pattern)];
			}
		}
		var result = [];
		for( c in children ) {
			var t = (cast c : Pattern).flat(...types );
			for( i in t ) {
				result.push( i );
			}
		}
		return result;
	}
}
