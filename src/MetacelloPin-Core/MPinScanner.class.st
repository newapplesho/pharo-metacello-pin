"
I find `spec repository: ...` sends in a method source, a Tonel class file, a FileTree
method file or a class loaded in the image. Each send becomes an `MPinOccurrence` with the
project name of the enclosing `spec baseline: 'Name' with: [ ... ]` and the platforms of
the enclosing `spec for: ... do: [ ... ]` blocks.
"
Class {
	#name : #MPinScanner,
	#superclass : #Object,
	#category : #'MetacelloPin-Core'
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
	"Record the attributes of every spec for: ... do: block around aNode, innermost first.
	Anything other than a literal symbol or array of symbols becomes nil, meaning any
	platform."

	| platforms current |
	platforms := OrderedCollection new.
	current := aNode parent.
	[ current isNil ] whileFalse: [
			(current isMessage and: [ current selector = #for:do: ]) ifTrue: [
				platforms add: (self platformsIn: current arguments first) ].
			current := current parent ].
	anOccurrence platforms: platforms asArray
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

{ #category : #private }
MPinScanner >> isRepositorySend: aNode [

	^ aNode isMessage and: [ aNode selector = #repository: ]
]

{ #category : #private }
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

{ #category : #scanning }
MPinScanner >> scanClass: aClass [

	^ aClass methods flatCollect: [ :method |
		  self scanMethodSource: method sourceCode owner: aClass name ]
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

{ #category : #scanning }
MPinScanner >> scanMethodSource: aString owner: anOwnerName [

	| ast |
	ast := [ RBParser parseMethod: aString ]
		       on: Error
		       do: [ :error | nil ].
	ast ifNil: [ ^ #(  ) ].
	^ (ast allChildren select: [ :node | self isRepositorySend: node ]) collect: [ :node |
		  self
			  occurrenceFor: node
			  in: aString
			  owner: anOwnerName
			  selector: ast selector ]
]

{ #category : #scanning }
MPinScanner >> scanTonelString: aString [

	^ (self tonelMethodsIn: aString) flatCollect: [ :each |
		  self scanMethodSource: each source owner: each className ]
]

{ #category : #scanning }
MPinScanner >> tonelMethodsIn: aString [
	"Tonel sources may come from remote repositories, hence MPinSafeTonelParser."

	^ (MPinSafeTonelParser parseString: aString) select: [ :each |
		  each isMethodDefinition ]
]
