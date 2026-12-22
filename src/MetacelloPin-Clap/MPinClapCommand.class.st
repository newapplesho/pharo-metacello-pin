"
I am the `metacello-pin` entry point on Pharo 14 and later. These versions send every
command line to Clap, Pharo's command line framework, instead of to `CommandLineHandler`
subclasses. I hand the arguments to `MPinCommand`.
"
Class {
	#name : #MPinClapCommand,
	#superclass : #ClapPharoApplication,
	#category : #'MetacelloPin-Clap'
}

{ #category : #'command line' }
MPinClapCommand class >> commandSpecification [

	<commandline>
	^ (ClapCommandSpec id: #'metacello-pin')
		  description: 'Pin Metacello baseline dependencies to commit SHAs';
		  commandClass: self;
		  addHelp;
		  addPositional: #words spec: [ :positional |
				  positional
					  description:
						  'check, pin, lock, load, outdated, update or help, then the directory (default: src)';
					  multiple: true;
					  defaultValue: [ :match | #(  ) ] ];
		  addFlag: #locked description: 'Fail if metacello.lock is missing or out of date';
		  addFlagWithPositional: #output description: 'Lock script written by lock';
		  addFlagWithPositional: #baseline description: 'Baseline that load loads';
		  addFlagWithPositional: #lockfile
		  description: 'Where metacello.lock is, if not in the root of the repository';
		  addFlagWithPositional: #package
		  description: 'Baseline that update moves, as Name or Name@ref';
		  yourself
]

{ #category : #accessing }
MPinClapCommand >> arguments [

	| result |
	result := OrderedCollection withAll: (self positional: #words).
	(self hasFlag: #locked) ifTrue: [ result add: '--locked' ].
	(self hasFlag: #lockfile) ifTrue: [
		result add: '--lockfile=' , (self positional: #lockfile) ].
	(self hasFlag: #baseline) ifTrue: [
		result add: '--baseline=' , (self positional: #baseline) ].
	(self hasFlag: #output) ifTrue: [
		result add: '--output=' , (self positional: #output) ].
	(self hasFlag: #package) ifTrue: [
		result add: '--package=' , (self positional: #package) ].
	^ result
]

{ #category : #execution }
MPinClapCommand >> execute [

	| command |
	command := MPinCommand arguments: self arguments stdout: self context stdout.
	command run ifNotNil: [ :message | ^ self exitFailure: message ].
	command shouldSaveImage ifTrue: [ ^ Smalltalk snapshot: true andQuit: true ].
	self exitSuccess
]
