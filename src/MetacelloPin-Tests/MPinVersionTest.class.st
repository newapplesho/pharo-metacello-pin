"
I test how `MPinVersion` parses and orders tag names.
"
Class {
	#name : #MPinVersionTest,
	#superclass : #TestCase,
	#category : #'MetacelloPin-Tests'
}

{ #category : #tests }
MPinVersionTest >> testComparesNumbersNotText [

	self assert: (MPinVersion fromString: 'v1.9.0') < (MPinVersion fromString: 'v1.10.0').
	self assert: (MPinVersion fromString: '0.2') < (MPinVersion fromString: 'v0.2.1').
	self deny: (MPinVersion fromString: 'v2.0.0') < (MPinVersion fromString: 'v1.99.99')
]

{ #category : #tests }
MPinVersionTest >> testReadsPlainVersions [

	self assert: (MPinVersion fromString: 'v1.2.3') numbers equals: #( 1 2 3 ).
	self assert: (MPinVersion fromString: 'V2') numbers equals: #( 2 ).
	self assert: (MPinVersion fromString: '0.10') numbers equals: #( 0 10 ).
	self assert: (MPinVersion fromString: 'v1.2.3') name equals: 'v1.2.3'
]

{ #category : #tests }
MPinVersionTest >> testRejectsOtherTags [

	#( 'main' 'v1.0.0-rc1' 'release-2' 'v1..2' 'v' '' '1.2.3.4.5' 'v1.x' ) do: [ :each |
		self assert: (MPinVersion fromString: each) isNil description: each ].
	self assert: (MPinVersion fromString: nil) isNil
]

{ #category : #tests }
MPinVersionTest >> testTrailingZerosAreEqual [

	self assert: (MPinVersion fromString: 'v1.2') equals: (MPinVersion fromString: '1.2.0').
	self
		assert: (MPinVersion fromString: 'v1.2') hash
		equals: (MPinVersion fromString: '1.2.0') hash
]
