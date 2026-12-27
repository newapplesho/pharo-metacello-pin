"
I find `spec repository: ...` sends in a method source, a Tonel class file or a FileTree
method file. Each send becomes an `MPinOccurrence` with the
project name of the enclosing `spec baseline: 'Name' with: [ ... ]` and the platforms of
the enclosing `spec for: ... do: [ ... ]` blocks. For a method I cannot parse I signal
`MPinUnparsableMethod` and go on.
"
Class {
	#name : #MPinScanner,
	#superclass : #Object,
	#category : #'MetacelloPin-Core-Reading'
}

{ #category : #'file tree' }
MPinScanner class >> fileTreeHeaderSizeIn: aString [
	"Answer the size of the first line of a FileTree method file, with its line ending."

	| index |
	index := aString findFirst: [ :each | each = Character cr or: [ each = Character lf ] ].
	index = 0 ifTrue: [ ^ aString size ].
	((aString at: index) = Character cr and: [
		 index < aString size and: [ (aString at: index + 1) = Character lf ] ]) ifTrue: [
		^ index + 1 ].
	^ index
]

{ #category : #'file tree' }
MPinScanner class >> fileTreeSourceIn: aString [
	"Answer the method source that follows the protocol line."

	^ aString allButFirst: (self fileTreeHeaderSizeIn: aString)
]

{ #category : #accessing }
MPinScanner class >> kinds [

	^ Dictionary new
		  at: #baseline:with: put: #baseline;
		  at: #project:with: put: #project;
		  at: #package:with: put: #package;
		  yourself
]

{ #category : #private }
MPinScanner >> assignProjectOf: aNode to: anOccurrence [

	| spec name |
	spec := self enclosingSpecOf: aNode.
	spec ifNil: [ ^ self ].
	anOccurrence kind: (self class kinds at: spec selector).
	name := spec arguments first.
	name isLiteralNode ifTrue: [ anOccurrence projectName: name value asString ]
]

{ #category : #private }
MPinScanner >> assignCommentAfter: anIndex in: aSource to: anOccurrence [
	"Record the comment that follows the string literal ending at anIndex after only spaces
	or tabs, as pin writes it: the pinned string, a space, then the original ref such as
	v1.2.0 in a comment."

	| index stop |
	index := anIndex + 1.
	[ index <= aSource size and: [ (aSource at: index) = Character space or: [
			  (aSource at: index) = Character tab ] ] ] whileTrue: [ index := index + 1 ].
	(index <= aSource size and: [ (aSource at: index) = $" ]) ifFalse: [ ^ self ].
	stop := aSource indexOf: $" startingAt: index + 1.
	stop = 0 ifTrue: [ ^ self ].
	anOccurrence
		refComment: (aSource copyFrom: index + 1 to: stop - 1) trimBoth
		stop: stop
]

{ #category : #private }
MPinScanner >> assignPlatformsOf: aNode to: anOccurrence [

	anOccurrence platforms: (MPinPlatforms blocks: (self platformsAround: aNode))
]

{ #category : #private }
MPinScanner >> enclosingSpecOf: aNode [

	| current kinds |
	kinds := self class kinds.
	current := aNode parent.
	[
	current isNil or: [ current isMessage and: [ kinds includesKey: current selector ] ] ]
		whileFalse: [ current := current parent ].
	^ current
]

{ #category : #testing }
MPinScanner >> isRepositorySend: aNode [

	^ aNode isMessage and: [ aNode selector = #repository: ]
]

{ #category : #scanning }
MPinScanner >> occurrenceFor: aNode in: aSource owner: anOwnerName selector: aSelector [

	| argument occurrence |
	argument := aNode arguments first.
	occurrence := MPinOccurrence new
		              ownerName: anOwnerName;
		              selector: aSelector;
		              yourself.
	(argument isLiteralNode and: [ argument value isString ]) ifTrue: [
			occurrence
				reference: (MPinReference fromString: argument value);
				literalSource: argument sourceCode;
				sourceStart: argument start stop: argument stop.
			self assignCommentAfter: argument stop in: aSource to: occurrence ].
	self assignProjectOf: aNode to: occurrence.
	self assignPlatformsOf: aNode to: occurrence.
	^ occurrence
]

{ #category : #accessing }
MPinScanner >> platformsAround: aNode [
	"Answer the attributes of every spec for: ... do: block around aNode, innermost first.
	Anything other than a literal symbol or array of symbols becomes nil, meaning any
	platform."

	| platforms current |
	platforms := OrderedCollection new.
	current := aNode parent.
	[ current isNil ] whileFalse: [
			(current isMessage and: [ current selector = #for:do: ]) ifTrue: [
				platforms add: (self platformsIn: current arguments first) ].
			current := current parent ].
	^ platforms
]

{ #category : #private }
MPinScanner >> platformsIn: aNode [

	| value |
	aNode isLiteralNode ifFalse: [ ^ nil ].
	value := aNode value.
	value isSymbol ifTrue: [ ^ { value } ].
	(value isArray and: [ value allSatisfy: [ :each | each isSymbol ] ]) ifTrue: [ ^ value ].
	^ nil
]

{ #category : #scanning }
MPinScanner >> scanFileTreeMethod: aString owner: anOwnerName [

	^ self scanMethodSource: (self class fileTreeSourceIn: aString) owner: anOwnerName
]

{ #category : #parsing }
MPinScanner >> parse: aString owner: anOwnerName [
	"Answer the syntax tree of the method source aString. If it cannot be parsed, signal
	MPinUnparsableMethod, and answer nil if that is not handled."

	^ [ RBParser parseMethod: aString ]
		  on: Error
		  do: [ :error |
				  MPinUnparsableMethod signal: 'cannot parse ' , anOwnerName asString , '>>'
						  , (aString lines ifEmpty: [ '' ] ifNotEmpty: [ :lines | lines first ]) ]
]

{ #category : #parsing }
MPinScanner >> parseTonel: aString [
	"Answer the definitions in a Tonel file, or signal MPinError. The file may come from a
	remote repository, hence MPinSafeTonelParser."

	^ [ MPinSafeTonelParser parseString: aString ]
		  on: Error - MPinError
		  do: [ :error |
				  MPinError signal: 'cannot parse Tonel: '
					  , (error messageText ifNil: [ error class name asString ]) ]
]

{ #category : #scanning }
MPinScanner >> scanMethodSource: aString owner: anOwnerName [

	| ast |
	ast := self parse: aString owner: anOwnerName.
	ast ifNil: [ ^ #(  ) ].
	^ (ast allChildren select: [ :node | self isRepositorySend: node ]) collect: [ :node |
		  self
			  occurrenceFor: node
			  in: aString
			  owner: anOwnerName
			  selector: ast selector ]
]

{ #category : #parsing }
MPinScanner >> superclassNameIn: aString [
	"Answer the superclass of the class in a Tonel file, or nil if it has no class."

	^ (self parseTonel: aString)
		  detect: [ :each | each isClassDefinition ]
		  ifFound: [ :each | each superclassName asString ]
		  ifNone: [ nil ]
]

{ #category : #scanning }
MPinScanner >> scanTonelString: aString [

	^ (self tonelMethodsIn: aString) flatCollect: [ :each |
		  self scanMethodSource: each source owner: each className ]
]

{ #category : #parsing }
MPinScanner >> tonelMethodSourcesIn: aString [

	^ (self tonelMethodsIn: aString) collect: [ :each | each source ]
]

{ #category : #private }
MPinScanner >> tonelMethodsIn: aString [

	^ (self parseTonel: aString) select: [ :each | each isMethodDefinition ]
]
