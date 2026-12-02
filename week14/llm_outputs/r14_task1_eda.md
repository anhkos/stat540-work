Sure! Here are five exploratory data analysis (EDA) questions you can ask of your Diamonds dataset using `ggplot2` and their corresponding R codes:

1. **Question:** How does carat weight affect price?
   ```R
   library(ggplot2)
   
   ggplot(diamonds, aes(x = carat)) +
     geom_histogram(aes(y = ..count..), bins = 30) + 
     labs(title = "Distribution of Carat Weight", x = "Carat Weight") +
     theme_minimal()
     
   ggplot(diamonds, aes(x = price / 1000)) +
     geom_point(aes(color = carat)) +
     scale_color_gradient(low="blue", high="red") + 
     labs(title = "Price vs Carat Weight", x = "Price (in thousands)", y = "") +
     theme_minimal()
   ```

2. **Question:** How does the color of a diamond affect its price?
   ```R
   ggplot(diamonds, aes(x = cut)) + 
     geom_bar(aes(y = ..count..), fill = "lightblue", alpha=0.7) +
     labs(title="Distribution by Cut Type") +
     theme_minimal()
   
   ggplot(diamonds, aes(x = color, y = price / 1000, fill = cut)) + 
     geom_boxplot() +
     scale_fill_manual(values=c("lightblue", "pink")) +
     labs(title = "Price Distribution by Color and Cut Type") +
     theme_minimal()
   ```

3. **Question:** How does the clarity of a diamond affect its price?
   ```R
   ggplot(diamonds, aes(x = cut)) + 
     geom_bar(aes(y = ..count..), fill="lightblue", alpha=0.7) +
     labs(title="Distribution by Cut Type") +
     theme_minimal()
   
   ggplot(diamonds, aes(x = clarity, y = price / 1000, fill = cut)) + 
     geom_boxplot() +
     scale_fill_manual(values=c("lightblue", "pink")) +
     labs(title = "Price Distribution by Clarity and Cut Type") +
     theme_minimal()
   ```

4. **Question:** How does the depth of a diamond affect its price?
   ```R
   ggplot(diamonds, aes(x = cut)) + 
     geom_bar(aes(y = ..count..), fill="lightblue", alpha=0.7) +
     labs(title="Distribution by Cut Type") +
     theme_minimal()
   
   ggplot(diamonds, aes(x = depth, y = price / 1000, fill = cut)) + 
     geom_boxplot() +
     scale_fill_manual(values=c("lightblue", "pink")) +
     labs(title = "Price Distribution by Depth and Cut Type") +
     theme_minimal()
   ```

5. **Question:** How does the table characteristic affect its price?
   ```R
   ggplot(diamonds, aes(x = cut)) + 
     geom_bar(aes(y = ..count..), fill="lightblue", alpha=0.7) +
     labs(title="Distribution by Cut Type") +
     theme_minimal()
   
   ggplot(diamonds, aes(x = table, y = price / 1000, fill = cut)) + 
     geom_boxplot() +
     scale_fill_manual(values=c("lightblue", "pink")) +
     labs(title = "Price Distribution by Table and Cut Type") +
     theme_minimal()
   ```

These plots will help you visualize the relationships between different characteristics of diamonds (like carat, color, clarity) with their prices. Adjust colors or themes as needed for better visualization!
