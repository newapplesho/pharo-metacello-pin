"
I load metacello-pin. Groups: Core (core and CLI), GUI, Tests, and default (all of them).
On Pharo 14 and 15, Core also loads MetacelloPin-Clap, the command line entry point for
Clap (the command line framework of Pharo 14 and later).
"
Class {
	#name : #BaselineOfMetacelloPin,
	#superclass : #BaselineOf,
	#category : #BaselineOfMetacelloPin
}

{ #category : #baselines }
BaselineOfMetacelloPin >> baseline: spec [

	<baseline>
	spec for: #common do: [
			spec
				package: 'MetacelloPin-Core';
				package: 'MetacelloPin-CLI' with: [ spec requires: #( 'MetacelloPin-Core' ) ];
				package: 'MetacelloPin-GUI' with: [ spec requires: #( 'MetacelloPin-Core' ) ];
				package: 'MetacelloPin-Tests' with: [ spec requires: #( 'MetacelloPin-Core' ) ].
			spec
				group: 'Core' with: #( 'MetacelloPin-Core' 'MetacelloPin-CLI' );
				group: 'GUI' with: #( 'Core' 'MetacelloPin-GUI' );
				group: 'Tests' with: #( 'Core' 'MetacelloPin-Tests' );
				group: 'default' with: #( 'GUI' 'Tests' ) ].
	spec
		for: #( #'pharo14.x' #'pharo15.x' )
		do: [ "Pharo 14 and later hand every command line to Clap, hence the Clap command.
			Add the attribute of each new Pharo version here."
				spec
					package: 'MetacelloPin-Clap'
					with: [ spec requires: #( 'MetacelloPin-CLI' ) ].
				spec group: 'Core' with: #( 'MetacelloPin-Clap' ) ]
]
