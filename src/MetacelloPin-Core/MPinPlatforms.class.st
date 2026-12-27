"
I am the `spec for: ... do:` blocks around one request in a baseline, and decide whether
Metacello reads it. `blocks` holds the attributes of each block, innermost first: an array of
symbols, or nil for a block whose argument is not a literal, which counts as any platform.
"
Class {
	#name : #MPinPlatforms,
	#superclass : #Object,
	#instVars : [
		'blocks'
	],
	#category : #'MetacelloPin-Core-Reading'
}

{ #category : #accessing }
MPinPlatforms class >> imageAttributes [
	"Answer the platform attributes of this image, the symbols that Metacello matches
	against spec for: blocks, such as #(#common
	#squeakCommon #pharo #'pharo13.x' #'pharo13.0.x'). Smalltalk image
	metacelloPlatformAttributes is gone from Pharo 14 on; asking a Metacello project works
	on Pharo 12 to 15."

	^ { #common } , MetacelloMCBaselineProject new platformAttributes
]

{ #category : #'instance creation' }
MPinPlatforms class >> blocks: aCollection [

	^ self new
		  setBlocks: aCollection;
		  yourself
]

{ #category : #comparing }
MPinPlatforms >> = anObject [

	^ self class = anObject class and: [ blocks = anObject blocks ]
]

{ #category : #testing }
MPinPlatforms >> appliesTo: aCollectionOfAttributes [
	"Answer whether Metacello reads the request on a platform with these attributes: every
	block must name one of them or #common."

	^ blocks allSatisfy: [ :block |
		  block isNil or: [
			  block anySatisfy: [ :each |
				  each = #common or: [ aCollectionOfAttributes includes: each ] ] ] ]
]

{ #category : #accessing }
MPinPlatforms >> blocks [

	^ blocks
]

{ #category : #comparing }
MPinPlatforms >> hash [

	^ blocks hash
]

{ #category : #testing }
MPinPlatforms >> isEmpty [

	^ blocks isEmpty
]

{ #category : #accessing }
MPinPlatforms >> label [
	"Answer the platforms the request is restricted to, such as '#gemstone', or an empty
	string if it applies to every platform."

	^ ' and ' join: ((blocks reject: [ :each | each isNil or: [ each includes: #common ] ])
			   collect: [ :each |
				   ' ' join: (each collect: [ :attribute | attribute printString ]) ])
]

{ #category : #printing }
MPinPlatforms >> printOn: aStream [

	super printOn: aStream.
	aStream
		space;
		print: blocks
]

{ #category : #initialization }
MPinPlatforms >> setBlocks: aCollection [

	blocks := (aCollection collect: [ :each | each ifNotNil: [ each asArray ] ]) asArray
]

{ #category : #accessing }
MPinPlatforms >> simplified [
	"Answer the same restrictions without the blocks that do not restrict anything. Blocks
	that just say #common stay if there is another one, because their place matters to
	specificityOn:."

	| literals |
	literals := blocks copyWithout: nil.
	^ self class blocks: ((literals allSatisfy: [ :each | each = #( #common ) ])
			   ifTrue: [ #(  ) ]
			   ifFalse: [ literals ])
]

{ #category : #accessing }
MPinPlatforms >> specificityOn: aCollectionOfAttributes [
	"When a baseline names a project more than once, Metacello takes the block whose
	attribute comes last in the platform attributes, which go from #common to the exact
	version, such as #'pharo13.0.x'. Only the innermost block counts, and a request outside
	any block comes first."

	blocks ifEmpty: [ ^ 0 ].
	^ (blocks first collect: [ :each | aCollectionOfAttributes indexOf: each ]) max max: 1
]
