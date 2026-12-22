"
I am one `spec repository: ...` send in a baseline method. I know the class and selector
I was found in, which project the repository belongs to (from the enclosing
`spec baseline:with:`, `spec project:with:` or `spec package:with:`), the platforms of the
enclosing `spec for:do:` blocks, the string literal and its position for in-place
replacement, and the comment right after it, where a pinned reference keeps its original
ref (the branch or tag it was pinned from). `pin`, `outdated` and `update` leave their result
in `outcome`, an `MPinOutcome`.
"
Class {
	#name : #MPinOccurrence,
	#superclass : #Object,
	#instVars : [
		'reference',
		'literalSource',
		'projectName',
		'kind',
		'ownerName',
		'selector',
		'sourceStart',
		'sourceStop',
		'refComment',
		'commentStop',
		'platforms',
		'outcome'
	],
	#category : #'MetacelloPin-Core-Reading'
}

{ #category : #printing }
MPinOccurrence class >> commentFor: aString [
	"Answer aString as a Smalltalk comment. The text may come from remote sources (branch,
	project or platform names), so double quotes become single quotes, to keep the text
	from closing the comment, and exclamation marks become periods, because CodeImporter,
	which evaluates the lock script, reads chunk format, where ! ends a piece of code even
	inside a comment."

	^ '"' , ((aString copyReplaceAll: '"' with: '''') copyReplaceAll: '!' with: '.') , '"'
]

{ #category : #testing }
MPinOccurrence >> canBeUpdated [
	"Answer whether outdated and update look at me: I must be a supported reference that is
	already pinned to a commit SHA."

	^ self isPinnable and: [ self isPinned ]
]

{ #category : #outcome }
MPinOccurrence >> failWith: aString [

	outcome := MPinFailureOutcome message: aString
]

{ #category : #testing }
MPinOccurrence >> hasFailed [

	^ outcome notNil and: [ outcome isFailure ]
]

{ #category : #copying }
MPinOccurrence >> inside: aCollectionOfBlocks [
	"Answer a copy of me inside more spec for: blocks, those around the message that ran my
	method. They are attributes as in MPinPlatforms, innermost first."

	^ self copy
		  platforms: (MPinPlatforms blocks: self platforms blocks , aCollectionOfBlocks);
		  yourself
]

{ #category : #testing }
MPinOccurrence >> isOutdated [

	^ self updates notEmpty
]

{ #category : #testing }
MPinOccurrence >> isPinnable [

	^ self unsupportedReason isNil
]

{ #category : #testing }
MPinOccurrence >> isSameReferenceAs: anOccurrence [
	"Answer whether anOccurrence, which may come from another scan, is the same reference in
	the same method."

	^ self location = anOccurrence location and: [
		  projectName = anOccurrence projectName and: [
			  reference url = anOccurrence reference url ] ]
]

{ #category : #testing }
MPinOccurrence >> isPinned [

	^ reference notNil and: [ reference isPinned ]
]

{ #category : #accessing }
MPinOccurrence >> kind [

	^ kind
]

{ #category : #accessing }
MPinOccurrence >> kind: aSymbol [

	kind := aSymbol
]

{ #category : #accessing }
MPinOccurrence >> literalSource [

	^ literalSource
]

{ #category : #accessing }
MPinOccurrence >> literalSource: aString [

	literalSource := aString
]

{ #category : #accessing }
MPinOccurrence >> location [

	^ ownerName asString , '>>' , selector asString
]

{ #category : #testing }
MPinOccurrence >> needsPin [

	^ self isPinnable and: [ self isPinned not ]
]

{ #category : #outcome }
MPinOccurrence >> note [

	^ outcome
		  ifNil: [ self unsupportedReason ifNil: [ '' ] ]
		  ifNotNil: [ outcome note ]
]

{ #category : #outcome }
MPinOccurrence >> outcome [
	"Answer the MPinOutcome of the last command, or nil if there was none."

	^ outcome
]

{ #category : #outcome }
MPinOccurrence >> outcome: anOutcome [

	outcome := anOutcome
]

{ #category : #accessing }
MPinOccurrence >> originalRef [
	"Answer the ref written in the comment after a pinned string, such as v1.2.0 when pin
	wrote 'github://o/p:<sha>/src' followed by v1.2.0 in a comment. Answer nil if there is
	no comment or its text is not a safe ref name."

	^ (refComment notNil and: [ MPinReference isSafeName: refComment ])
		  ifTrue: [ refComment ]
		  ifFalse: [ nil ]
]

{ #category : #accessing }
MPinOccurrence >> ownerName [

	^ ownerName
]

{ #category : #accessing }
MPinOccurrence >> ownerName: aString [

	ownerName := aString
]

{ #category : #accessing }
MPinOccurrence >> platforms [
	"Answer the MPinPlatforms of the spec for: blocks around me."

	^ platforms ifNil: [ platforms := MPinPlatforms blocks: #(  ) ]
]

{ #category : #accessing }
MPinOccurrence >> platforms: aPlatforms [

	platforms := aPlatforms
]

{ #category : #accessing }
MPinOccurrence >> pinnedSha [

	^ reference ref asLowercase
]

{ #category : #printing }
MPinOccurrence >> printOn: aStream [

	aStream
		nextPutAll: '[';
		nextPutAll: self statusString;
		nextPutAll: '] ';
		nextPutAll: self location;
		space;
		nextPutAll: (projectName ifNil: [ '-' ]);
		space;
		nextPutAll: (reference ifNil: [ literalSource ] ifNotNil: [ :r | r url ]).
	self platforms label ifNotEmpty: [ :label |
		aStream
			nextPutAll: ' (for ';
			nextPutAll: label;
			nextPut: $) ]
]

{ #category : #accessing }
MPinOccurrence >> projectName [

	^ projectName
]

{ #category : #accessing }
MPinOccurrence >> projectName: aString [

	projectName := aString
]

{ #category : #accessing }
MPinOccurrence >> refComment [

	^ refComment
]

{ #category : #accessing }
MPinOccurrence >> refComment: aString stop: anIndex [

	refComment := aString.
	commentStop := anIndex
]

{ #category : #accessing }
MPinOccurrence >> reference [

	^ reference
]

{ #category : #accessing }
MPinOccurrence >> reference: aReference [

	reference := aReference
]

{ #category : #accessing }
MPinOccurrence >> replacementStop [
	"Answer where update stops replacing: the end of the ref comment if there is one, so the
	old ref goes too, else the end of the string literal."

	^ commentStop ifNil: [ sourceStop ]
]

{ #category : #accessing }
MPinOccurrence >> selector [

	^ selector
]

{ #category : #accessing }
MPinOccurrence >> selector: aSymbol [

	selector := aSymbol
]

{ #category : #accessing }
MPinOccurrence >> sourceStart [

	^ sourceStart
]

{ #category : #accessing }
MPinOccurrence >> sourceStart: aStart stop: aStop [

	sourceStart := aStart.
	sourceStop := aStop
]

{ #category : #accessing }
MPinOccurrence >> sourceStop [

	^ sourceStop
]

{ #category : #outcome }
MPinOccurrence >> statusString [

	outcome ifNotNil: [ ^ outcome status ].
	self isPinnable ifFalse: [ ^ 'unsupported' ].
	^ self isPinned
		  ifTrue: [ 'pinned' ]
		  ifFalse: [ 'unpinned' ]
]

{ #category : #accessing }
MPinOccurrence >> unsupportedReason [

	reference ifNil: [ ^ 'repository is not a string literal' ].
	reference isSupported ifFalse: [ ^ 'repository scheme not supported: ' , reference url ].
	reference isWellFormed ifFalse: [ ^ 'malformed repository description' ].
	kind = #baseline ifTrue: [
			(projectName notNil and: [
				 projectName notEmpty and: [
					 projectName allSatisfy: [ :each | MPinReference isAsciiAlphaNumeric: each ] ] ])
				ifFalse: [ ^ 'baseline name must be alphanumeric' ].
			^ nil ].
	kind = #package ifTrue: [
			(MPinReference isSafeName: projectName) ifFalse: [
				^ 'package name must be made of letters, digits, ., _ and -' ].
			^ nil ].
	^ 'only spec baseline:with: and spec package:with: are supported'
]

{ #category : #testing }
MPinOccurrence >> isPackage [

	^ kind = #package
]

{ #category : #rewriting }
MPinOccurrence >> literalFor: anUpdate [
	"Answer the string pinned to the SHA of anUpdate, with its ref as a comment."

	^ (reference pinnedTo: anUpdate sha) printString , ' '
	  , (self class commentFor: anUpdate label)
]

{ #category : #outcome }
MPinOccurrence >> updates [
	"Answer the versions I can move to, newest first. Empty until outdated has looked."

	^ outcome ifNil: [ #(  ) ] ifNotNil: [ outcome updates ]
]

{ #category : #testing }
MPinOccurrence >> wasChanged [

	^ outcome notNil and: [ outcome isChange ]
]
