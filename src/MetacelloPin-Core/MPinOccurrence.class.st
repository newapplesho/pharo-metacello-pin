"
I am one `spec repository: ...` send in a baseline method. I know the class and selector
I was found in, which project the repository belongs to (from the enclosing
`spec baseline:with:`, `spec project:with:` or `spec package:with:`), the platforms of the
enclosing `spec for:do:` blocks, the string literal and its position for in-place
replacement, and the comment right after it, where a pinned reference keeps its original
ref (the branch or tag it was pinned from). Pinning
adds the resolved commit SHA or the error; `outdated` adds the versions I can move to
(`updates`), and `update` the one I moved to (`appliedUpdate`).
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
		'requiredBy',
		'resolvedSha',
		'refLabel',
		'errorMessage',
		'sourceStart',
		'sourceStop',
		'refComment',
		'commentStop',
		'updates',
		'appliedUpdate',
		'platforms'
	],
	#category : #'MetacelloPin-Core'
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

{ #category : #accessing }
MPinOccurrence >> appliedUpdate [

	^ appliedUpdate
]

{ #category : #accessing }
MPinOccurrence >> appliedUpdate: anUpdate [

	appliedUpdate := anUpdate
]

{ #category : #testing }
MPinOccurrence >> appliesTo: aCollectionOfAttributes [
	"Answer whether Metacello reads me on a platform with these attributes: every spec for:
	block around me must name one of them or #common. A spec for: block whose argument is
	not a literal (recorded as nil) matches any platform."

	^ self platforms allSatisfy: [ :each |
		  each isNil or: [
			  each anySatisfy: [ :attribute |
				  attribute = #common or: [ aCollectionOfAttributes includes: attribute ] ] ] ]
]

{ #category : #testing }
MPinOccurrence >> canBeUpdated [
	"Answer whether outdated and update look at me: I must be a supported GitHub reference
	that is already pinned to a commit SHA."

	^ self isPinnable and: [ self isPinned ]
]

{ #category : #accessing }
MPinOccurrence >> commentStop [

	^ commentStop
]

{ #category : #accessing }
MPinOccurrence >> errorMessage [

	^ errorMessage
]

{ #category : #accessing }
MPinOccurrence >> errorMessage: aString [

	errorMessage := aString
]

{ #category : #testing }
MPinOccurrence >> isOutdated [

	^ updates notNil and: [ updates notEmpty ]
]

{ #category : #testing }
MPinOccurrence >> isPinnable [

	^ self unsupportedReason isNil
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

{ #category : #accessing }
MPinOccurrence >> note [

	errorMessage ifNotNil: [ ^ errorMessage ].
	self unsupportedReason ifNotNil: [ :reason | ^ reason ].
	appliedUpdate ifNotNil: [
		^ (self originalRef ifNil: [ self pinnedSha first: 7 ]) , ' -> '
		  , appliedUpdate description ].
	resolvedSha ifNotNil: [ ^ refLabel , ' -> ' , resolvedSha ].
	updates ifNotNil: [ ^ self updatesNote ].
	^ ''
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
MPinOccurrence >> ownerName: aString [

	ownerName := aString
]

{ #category : #accessing }
MPinOccurrence >> pinnedLiteral [

	^ (reference pinnedTo: resolvedSha) printString , ' '
	  , (self class commentFor: refLabel)
]

{ #category : #accessing }
MPinOccurrence >> platformLabel [
	"Answer the platforms I am restricted to, such as '#gemstone', or nil if I apply to
	every platform."

	| names |
	names := (self platforms reject: [ :each | each isNil or: [ each includes: #common ] ])
		         collect: [ :each | ' ' join: (each collect: [ :attribute | attribute printString ]) ].
	names ifEmpty: [ ^ nil ].
	^ ' and ' join: names
]

{ #category : #accessing }
MPinOccurrence >> platforms [
	"Answer the attributes of the spec for: blocks around me, innermost first: one array of
	symbols per block, or nil for a block whose argument is not a literal."

	^ platforms ifNil: [ #(  ) ]
]

{ #category : #accessing }
MPinOccurrence >> platforms: anArray [

	platforms := anArray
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
	self platformLabel ifNotNil: [ :label |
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
MPinOccurrence >> refLabel [

	^ refLabel
]

{ #category : #accessing }
MPinOccurrence >> refLabel: aString [

	refLabel := aString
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
MPinOccurrence >> requiredBy [

	^ requiredBy
]

{ #category : #accessing }
MPinOccurrence >> requiredBy: aString [

	requiredBy := aString
]

{ #category : #accessing }
MPinOccurrence >> resolvedSha [

	^ resolvedSha
]

{ #category : #accessing }
MPinOccurrence >> resolvedSha: aString [

	resolvedSha := aString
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

{ #category : #accessing }
MPinOccurrence >> statusString [

	errorMessage ifNotNil: [ ^ 'error' ].
	appliedUpdate ifNotNil: [ ^ 'updated' ].
	resolvedSha ifNotNil: [ ^ 'pinned now' ].
	self isPinnable ifFalse: [ ^ 'unsupported' ].
	updates ifNotNil: [
			self originalRef ifNil: [ ^ 'no ref' ].
			^ updates
				  ifEmpty: [ 'up to date' ]
				  ifNotEmpty: [ 'outdated' ] ].
	^ self isPinned
		  ifTrue: [ 'pinned' ]
		  ifFalse: [ 'unpinned' ]
]

{ #category : #accessing }
MPinOccurrence >> unsupportedReason [

	reference ifNil: [ ^ 'repository is not a string literal' ].
	reference isGitHub ifFalse: [ ^ 'repository scheme not supported: ' , reference url ].
	reference isWellFormed ifFalse: [ ^ 'malformed repository description' ].
	kind = #baseline ifTrue: [
			(projectName notNil and: [
				 projectName allSatisfy: [ :each | MPinReference isAsciiAlphaNumeric: each ] ])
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

{ #category : #accessing }
MPinOccurrence >> updatedLiteral: anUpdate [
	"Answer the string pinned to the SHA of anUpdate, with its ref as a comment."

	^ (reference pinnedTo: anUpdate sha) printString , ' '
	  , (self class commentFor: anUpdate label)
]

{ #category : #accessing }
MPinOccurrence >> updates [

	^ updates
]

{ #category : #accessing }
MPinOccurrence >> updates: aCollection [

	updates := aCollection
]

{ #category : #accessing }
MPinOccurrence >> updatesNote [
	"Answer the note after outdated, such as 'v1.2.0 -> v1.4.0 (1a2b3c4), v1.3.0 (5d6e7f8)'."

	| shown |
	self originalRef ifNil: [
		^ 'no ref comment after the SHA, so there is nothing to compare with' ].
	updates ifEmpty: [
			^ self originalRef , ((MPinVersion fromString: self originalRef)
				   ifNil: [ ' has no new commits' ]
				   ifNotNil: [ ' is the newest version' ]) ].
	shown := (updates first: (updates size min: 3)) collect: [ :each | each description ].
	^ self originalRef , ' -> ' , (', ' join: shown)
	  , (updates size > 3
			   ifTrue: [ ', ... (' , updates size printString , ' in all)' ]
			   ifFalse: [ '' ])
]
