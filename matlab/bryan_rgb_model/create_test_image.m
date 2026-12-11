img = zeros(200,500,3,'uint8');

%red section
img(:,1:100,1)=255;

%green section
img(:,101:200,2)=255;

%blue section
img(:,201:300,3)=255;

%yellow section
img(:,301:400,1)=255;
img(:,301:400,2)=255;

%white section
img(:,401:500,:)=255;

imwrite(img,'test.png');
disp('Successfully created test.png');
