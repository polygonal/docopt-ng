package docopt;

class OptionsShortcut extends NotRequired {

	public function new(...children:Pattern) {
		super(...children );
	}

	override function flat(...types:Pattern):Array<Pattern> {
		return super.flat(...types );
	}
}
