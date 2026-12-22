"
I am one method of a baseline: the name of its class and its source. `occurrences` are the
references in it. `isBaseline` and `occurrencesCalling:` tell `MPinBaselineRun` what Metacello
runs.
"
Class {
	#name : #MPinBaselineMethod,
	#superclass : #Object,
	#instVars : [
		'className',
		'source',
		'ast'
	],
	#category : #'MetacelloPin-Core-Reading'
}

{ #category : #'instance creation' }
MPinBaselineMethod class >> className: aString source: aMethodSource [

	^ self new
		  setClassName: aString source: aMethodSource;
		  yourself
]

{ #category : #comparing }
MPinBaselineMethod >> = anObject [

	^ self class = anObject class and: [
		  className = anObject className and: [ source = anObject source ] ]
]

{ #category : #private }
MPinBaselineMethod >> ast [
	"Answer my syntax tree, or nil if I cannot be parsed. Remember that too, so that
	MPinUnparsableMethod is signalled only once."

	ast ifNil: [ ast := (MPinScanner new parse: source owner: className) ifNil: [ false ] ].
	^ ast == false ifTrue: [ nil ] ifFalse: [ ast ]
]

{ #category : #accessing }
MPinBaselineMethod >> className [

	^ className
]

{ #category : #comparing }
MPinBaselineMethod >> hash [

	^ className hash bitXor: source hash
]

{ #category : #testing }
MPinBaselineMethod >> isBaseline [
	"Answer whether I have the <baseline> pragma, which is how Metacello finds the method to
	start with."

	^ self ast notNil and: [
		  self ast pragmas anySatisfy: [ :each | each selector = #baseline ] ]
]

{ #category : #accessing }
MPinBaselineMethod >> occurrences [

	^ MPinScanner new scanMethodSource: source owner: className
]

{ #category : #accessing }
MPinBaselineMethod >> occurrencesCalling: aBlock [
	"Answer my occurrences in the order of the source. In place of each message to self or
	super, put the occurrences that aBlock answers for its receiver ('self' or 'super') and
	selector, inside the spec for: blocks around the message."

	| scanner |
	self ast ifNil: [ ^ #(  ) ].
	scanner := MPinScanner new.
	^ (self ast allChildren select: [ :each |
		   (scanner isRepositorySend: each) or: [ self isSentToSelf: each ] ]) flatCollect: [ :node |
		  (scanner isRepositorySend: node)
			  ifTrue: [ { (scanner occurrenceFor: node in: source owner: className selector: self selector) } ]
			  ifFalse: [
				  (aBlock value: node receiver name asString value: node selector) collect: [ :each |
					  each inside: (scanner platformsAround: node) ] ] ]
]

{ #category : #private }
MPinBaselineMethod >> isSentToSelf: aNode [
	"Answer whether aNode sends a message to self or super."

	^ aNode isMessage and: [
		  aNode receiver isVariable and: [ #( 'self' 'super' ) includes: aNode receiver name asString ] ]
]

{ #category : #accessing }
MPinBaselineMethod >> selector [

	^ self ast ifNotNil: [ :tree | tree selector ]
]

{ #category : #initialization }
MPinBaselineMethod >> setClassName: aString source: aMethodSource [

	className := aString.
	source := aMethodSource
]

{ #category : #accessing }
MPinBaselineMethod >> source [

	^ source
]
